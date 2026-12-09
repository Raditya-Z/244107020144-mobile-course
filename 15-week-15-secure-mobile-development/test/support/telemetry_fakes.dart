import 'package:campus_notify/telemetry/beta_telemetry.dart';

/// Menampung pemanggilan telemetry agar halaman dan alur bisa diuji tanpa
/// menyentuh plugin Firebase.
class RecordingBetaTelemetry extends BetaTelemetry {
  final List<String> events = [];
  final List<Map<String, Object>> eventParameters = [];
  final List<Object> recordedErrors = [];
  int crashCount = 0;

  @override
  bool get isEnabled => true;

  @override
  Future<void> log(
    String name, {
    Map<String, Object?> parameters = const {},
  }) async {
    events.add(name);
    eventParameters.add(sanitizeEventParameters(parameters));
  }

  @override
  Future<void> recordVerificationError(Object error, StackTrace stack) async {
    recordedErrors.add(error);
  }

  @override
  void crashForVerification() {
    crashCount++;
  }

  String get dumpedParameters => eventParameters.toString();
}
