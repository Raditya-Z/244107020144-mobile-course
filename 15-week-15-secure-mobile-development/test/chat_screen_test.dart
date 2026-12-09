import 'package:campus_notify/ai/ai_cache.dart';
import 'package:campus_notify/ai/ai_service.dart';
import 'package:campus_notify/ai/ai_usage_limiter.dart';
import 'package:campus_notify/features/ai/presentation/pages/chat_screen.dart';
import 'package:campus_notify/features/ai/presentation/providers/ai_providers.dart';
import 'package:campus_notify/providers/beta_telemetry_provider.dart';
import 'package:campus_notify/telemetry/beta_telemetry.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/ai_fakes.dart';
import 'support/telemetry_fakes.dart';

class _FakeAiService extends AiService {
  _FakeAiService() : super(keyStore: FakeAiKeyStore('test-key'));

  int calls = 0;

  @override
  Stream<String> askStream(
    String question, {
    List<AiTurn> history = const [],
  }) async* {
    calls++;
    yield 'Halo';
    yield ' dunia';
  }
}

Widget _app({
  String? key,
  AiService? service,
  MemoryAiStorage? storage,
  RecordingBetaTelemetry? telemetry,
}) {
  final memory = storage ?? MemoryAiStorage();

  return ProviderScope(
    overrides: [
      aiStorageProvider.overrideWithValue(memory),
      aiKeyStoreProvider.overrideWithValue(FakeAiKeyStore(key)),
      if (service != null) aiServiceProvider.overrideWithValue(service),
      if (telemetry != null) betaTelemetryProvider.overrideWithValue(telemetry),
    ],
    child: const MaterialApp(home: Scaffold(body: ChatScreen())),
  );
}

String _selectableText(WidgetTester tester) {
  return tester
      .widgetList<SelectableText>(find.byType(SelectableText))
      .map((widget) => widget.data ?? '')
      .join('\n');
}

void main() {
  testWidgets('tanpa kunci API menampilkan dialog dan fallback offline', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.textContaining('Kunci API belum diatur'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Apa itu Campus Notify?');
    await tester.tap(find.byTooltip('Kirim'));
    await tester.pumpAndSettle();

    expect(find.text('Kunci API Belum Diatur'), findsOneWidget);
    expect(find.text('Mode Offline'), findsOneWidget);

    await tester.tap(find.text('Mode Offline'));
    await tester.pumpAndSettle();

    expect(_selectableText(tester), contains('Campus Notify membantu'));
    expect(find.text('Mode offline'), findsOneWidget);

    // Data pribadi tidak dikirim, tetapi pesan pengguna tetap ditampilkan.
    expect(find.text('Apa itu Campus Notify?'), findsOneWidget);
  });

  testWidgets('data pribadi ditandai telah disamarkan', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'HP saya 081234567890');
    await tester.tap(find.byTooltip('Kirim'));
    await tester.pumpAndSettle();

    expect(find.textContaining('1 data pribadi disamarkan'), findsOneWidget);

    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();

    expect(find.text('Kunci API Belum Diatur'), findsNothing);
  });

  testWidgets(
    'streaming menampilkan jawaban dan cache mencegah panggilan ulang',
    (tester) async {
      final storage = MemoryAiStorage();
      final service = _FakeAiService();

      await tester.pumpWidget(
        _app(key: 'test-key', service: service, storage: storage),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Halo');
      await tester.tap(find.byTooltip('Kirim'));
      await tester.pumpAndSettle();

      expect(_selectableText(tester), contains('Halo dunia'));
      expect(service.calls, 1);
      expect(storage.values[AiUsageLimiter.storageKey], contains('"count":1'));
      expect(storage.values[AiResponseCache.storageKey], isNotNull);

      await tester.enterText(find.byType(TextField), 'Halo');
      await tester.tap(find.byTooltip('Kirim'));
      await tester.pumpAndSettle();

      expect(service.calls, 1);
      expect(find.text('Dari cache lokal'), findsOneWidget);
    },
  );

  testWidgets('jawaban model dan cache dicatat sebagai event beta', (
    tester,
  ) async {
    final service = _FakeAiService();
    final telemetry = RecordingBetaTelemetry();

    await tester.pumpWidget(
      _app(key: 'test-key', service: service, telemetry: telemetry),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Pertanyaan privat 081234');
    await tester.tap(find.byTooltip('Kirim'));
    await tester.pumpAndSettle();

    expect(telemetry.events, [BetaEvent.aiAnswerReceived]);
    expect(telemetry.eventParameters.single['source'], 'model');

    await tester.enterText(find.byType(TextField), 'Pertanyaan privat 081234');
    await tester.tap(find.byTooltip('Kirim'));
    await tester.pumpAndSettle();

    expect(telemetry.events, [
      BetaEvent.aiAnswerReceived,
      BetaEvent.aiAnswerReceived,
    ]);
    expect(telemetry.eventParameters.last['source'], 'cache');

    // Event hanya membawa sumber dan panjang jawaban.
    expect(telemetry.dumpedParameters, isNot(contains('Pertanyaan')));
  });

  testWidgets('bubble lama tidak dibangun ulang saat pesan baru masuk', (
    tester,
  ) async {
    final service = _FakeAiService();

    await tester.pumpWidget(_app(key: 'test-key', service: service));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Pertama');
    await tester.tap(find.byTooltip('Kirim'));
    await tester.pumpAndSettle();

    final firstBubble = tester.widget<SelectableText>(
      find.byType(SelectableText).first,
    );

    await tester.enterText(find.byType(TextField), 'Kedua');
    await tester.tap(find.byTooltip('Kirim'));
    await tester.pumpAndSettle();

    final firstBubbleAfter = tester.widget<SelectableText>(
      find.byType(SelectableText).first,
    );

    expect(identical(firstBubble, firstBubbleAfter), isTrue);
  });
}
