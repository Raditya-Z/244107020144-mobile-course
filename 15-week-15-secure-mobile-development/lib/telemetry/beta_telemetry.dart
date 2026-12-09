import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';

import '../ai/privacy_guard.dart';

/// Nama event Analytics yang dikirim dari build beta.
///
/// Nilai yang dipakai sebagai parameter harus agregat: judul catatan, isi
/// percakapan AI, email, token, dan identifier perangkat tidak pernah dikirim.
abstract final class BetaEvent {
  static const String appOpened = 'beta_app_opened';
  static const String noteSaved = 'beta_note_saved';
  static const String aiAnswerReceived = 'beta_ai_answer_received';
  static const String telemetryVerified = 'beta_telemetry_verified';
}

const int _maxParameterValueLength = 32;
const PrivacyGuard _privacyGuard = PrivacyGuard();

/// Menyaring parameter event: hanya nilai sederhana, pendek, dan bebas pola
/// data pribadi yang boleh dikirim.
Map<String, Object> sanitizeEventParameters(Map<String, Object?> parameters) {
  final safe = <String, Object>{};

  for (final entry in parameters.entries) {
    final value = entry.value;
    switch (value) {
      case num():
        safe[entry.key] = value;
      case bool():
        safe[entry.key] = value;
      case String():
        final isShort = value.length <= _maxParameterValueLength;
        if (isShort && !_privacyGuard.hasSensitiveData(value)) {
          safe[entry.key] = value;
        }
    }
  }

  return safe;
}

abstract class BetaTelemetry {
  const BetaTelemetry();

  bool get isEnabled;

  Future<void> log(String name, {Map<String, Object?> parameters});

  /// Memastikan laporan error buatan benar-benar diterima layanan monitoring.
  Future<void> recordVerificationError(Object error, StackTrace stack);

  /// Crash fatal buatan; hanya boleh dipakai pada perangkat uji (build rilis).
  void crashForVerification();
}

class NoopBetaTelemetry extends BetaTelemetry {
  const NoopBetaTelemetry();

  @override
  bool get isEnabled => false;

  @override
  Future<void> log(String name, {Map<String, Object?> parameters = const {}}) {
    return Future.value();
  }

  @override
  Future<void> recordVerificationError(Object error, StackTrace stack) {
    return Future.value();
  }

  @override
  void crashForVerification() {}
}

class FirebaseBetaTelemetry extends BetaTelemetry {
  const FirebaseBetaTelemetry({
    required this.analytics,
    required this.crashlytics,
  });

  final FirebaseAnalytics analytics;
  final FirebaseCrashlytics crashlytics;

  @override
  bool get isEnabled => true;

  @override
  Future<void> log(
    String name, {
    Map<String, Object?> parameters = const {},
  }) async {
    await analytics.logEvent(
      name: name,
      parameters: sanitizeEventParameters(parameters),
    );
  }

  @override
  Future<void> recordVerificationError(Object error, StackTrace stack) async {
    await crashlytics.setCustomKey('beta_verification', 'true');
    await crashlytics.recordError(
      error,
      stack,
      information: const ['Dikirim dari halaman Diagnostik Beta.'],
    );
  }

  @override
  void crashForVerification() => crashlytics.crash();
}

/// Instans aktif, dipasang di `main()` setelah Firebase siap.
///
/// Default Noop supaya test dan mode debug tidak pernah memanggil plugin.
BetaTelemetry activeBetaTelemetry = const NoopBetaTelemetry();
