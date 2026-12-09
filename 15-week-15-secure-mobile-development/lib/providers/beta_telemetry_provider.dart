import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../telemetry/beta_telemetry.dart';

// Instans aktif dipasang di main(); provider hanya membungkusnya supaya
// halaman dan test bisa mengganti dengan dummy.
final betaTelemetryProvider = Provider<BetaTelemetry>(
  (ref) => activeBetaTelemetry,
);

class BetaBuildInfo {
  const BetaBuildInfo({
    required this.version,
    required this.buildNumber,
    required this.packageName,
    required this.isReleaseMode,
    required this.isTelemetryEnabled,
  });

  final String version;
  final String buildNumber;
  final String packageName;
  final bool isReleaseMode;
  final bool isTelemetryEnabled;

  String get label => '$version+build $buildNumber';
}

final betaBuildInfoProvider = FutureProvider<BetaBuildInfo>((ref) async {
  final info = await PackageInfo.fromPlatform();

  return BetaBuildInfo(
    version: info.version,
    buildNumber: info.buildNumber,
    packageName: info.packageName,
    isReleaseMode: kReleaseMode,
    isTelemetryEnabled: ref.watch(betaTelemetryProvider).isEnabled,
  );
});
