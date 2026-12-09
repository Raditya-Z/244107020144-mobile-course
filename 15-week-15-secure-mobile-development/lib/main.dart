import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'router.dart';
import 'messaging/push_service.dart';
import 'core/safe_logging.dart';
import 'data/api_client.dart';
import 'providers/auth_provider.dart';
import 'telemetry/beta_telemetry.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // TANPA BuildContext/ref/navigasi. Android: isolate terpisah;
  // iOS: tidak memerlukan isolate terpisah, tetap tidak boleh mengubah UI.
  await Firebase.initializeApp();

  debugLog('Pesan background diterima: id=${message.messageId}');
  debugLog('Data: ${describeFcmPayload(message.data)}');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp();

  setUpReleaseMonitoring();

  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  runApp(const ProviderScope(child: MyApp()));
}

/// Rute error build beta ke Crashlytics dan aktifkan telemetri non-sensitif.
///
/// Mode debug dibiarkan memakai handler bawaan supaya error tetap muncul di
/// konsol dan dashboard monitoring hanya berisi laporan tester.
void setUpReleaseMonitoring() {
  if (kDebugMode) {
    activeBetaTelemetry = const NoopBetaTelemetry();
    return;
  }

  final crashlytics = FirebaseCrashlytics.instance;
  unawaited(crashlytics.setCrashlyticsCollectionEnabled(true));

  FlutterError.onError = crashlytics.recordFlutterFatalError;
  PlatformDispatcher.instance.onError = (error, stack) {
    unawaited(crashlytics.recordError(error, stack, fatal: true));
    return true;
  };

  activeBetaTelemetry = FirebaseBetaTelemetry(
    analytics: FirebaseAnalytics.instance,
    crashlytics: crashlytics,
  );

  unawaited(activeBetaTelemetry.log(BetaEvent.appOpened));
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  PushService? _pushService;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      _pushService = PushService(
        devicesApi: buildDio(
          tokenStore: ref.read(tokenStoreProvider),
          authRepository: ref.read(authRepositoryProvider),
          baseUrl: const String.fromEnvironment('DEVICES_API_BASE_URL'),
        ),
        go: (route) {
          if (!mounted) return;
          debugLog('Navigasi ke route: $route');

          ref.read(routerProvider).go(route);
        },
      );

      try {
        await _pushService!.init();
      } catch (error) {
        debugLog('Inisialisasi push gagal: ${error.runtimeType}');
      }
    });
  }

  @override
  void dispose() {
    final service = _pushService;
    if (service != null) unawaited(service.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'Campus Notify',
      routerConfig: router,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
    );
  }
}
