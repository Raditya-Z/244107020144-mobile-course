import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:campus_notify/features/notes/presentation/pages/notes_page.dart';
import 'package:campus_notify/features/notes/presentation/providers/notes_providers.dart';
import 'package:campus_notify/providers/beta_telemetry_provider.dart';
import 'package:campus_notify/telemetry/beta_telemetry.dart';

import 'support/note_fakes.dart';
import 'support/telemetry_fakes.dart';

void main() {
  group('sanitizeEventParameters', () {
    test('nilai agregat sederhana dipertahankan', () {
      final result = sanitizeEventParameters({
        'source': 'model',
        'length': 128,
        'verified': true,
      });

      expect(result, {'source': 'model', 'length': 128, 'verified': true});
    });

    test('teks panjang, null, dan tipe nested dibuang', () {
      final result = sanitizeEventParameters({
        'isi': 'a' * 40,
        'objek': {'dalam': 1},
        'daftar': [1, 2],
        'kosong': null,
      });

      expect(result, isEmpty);
    });

    test('nilai bermuatan data pribadi dibuang', () {
      final result = sanitizeEventParameters({
        'email': 'radit@campus.ac.id',
        'telepon': '081234567890',
        'identitas': '3201234567890001',
      });

      expect(result, isEmpty);
    });
  });

  group('BetaEvent', () {
    test('nama event unik dan diberi awalan beta_', () {
      const names = [
        BetaEvent.appOpened,
        BetaEvent.noteSaved,
        BetaEvent.aiAnswerReceived,
        BetaEvent.telemetryVerified,
      ];

      expect(names.toSet().length, names.length);
      expect(names, everyElement(startsWith('beta_')));
    });
  });

  group('NoopBetaTelemetry', () {
    test('mode tanpa Firebase tidak mengirim apa pun', () async {
      const telemetry = NoopBetaTelemetry();

      expect(telemetry.isEnabled, isFalse);
      await telemetry.log(
        BetaEvent.noteSaved,
        parameters: const {'screen_name': 'notes'},
      );
      await telemetry.recordVerificationError(
        StateError('uji'),
        StackTrace.current,
      );
      expect(telemetry.crashForVerification, returnsNormally);
    });
  });

  testWidgets('menyimpan catatan mengirim event tanpa judul catatan', (
    tester,
  ) async {
    final repository = FakeNoteRepository();
    final telemetry = RecordingBetaTelemetry();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          noteRepositoryProvider.overrideWithValue(repository),
          betaTelemetryProvider.overrideWithValue(telemetry),
        ],
        child: const MaterialApp(home: NotesPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('add-note-fab')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('note-title-field')),
      'Rahasia tugas akhir',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('save-note-button')));
    await tester.pumpAndSettle();

    expect(telemetry.events, [BetaEvent.noteSaved]);
    expect(telemetry.eventParameters.single['screen_name'], 'notes');
    expect(telemetry.dumpedParameters, isNot(contains('Rahasia')));
  });
}
