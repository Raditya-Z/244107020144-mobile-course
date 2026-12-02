import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../providers/beta_telemetry_provider.dart';
import '../../../../telemetry/beta_telemetry.dart';

/// Halaman verifikasi telemetry untuk build beta (Langkah "Verifikasi
/// telemetry" modul Minggu 14): menampilkan versi/build kandidat, mengirim
/// satu event Analytics non-sensitif, mencatat satu error non-fatal, dan
/// crash fatal opsional pada perangkat uji saja.
class BetaDiagnosticsPage extends ConsumerStatefulWidget {
  const BetaDiagnosticsPage({super.key});

  @override
  ConsumerState<BetaDiagnosticsPage> createState() =>
      _BetaDiagnosticsPageState();
}

class _BetaDiagnosticsPageState extends ConsumerState<BetaDiagnosticsPage> {
  String? _lastAction;

  Future<void> _sendAnalyticsEvent() async {
    await ref
        .read(betaTelemetryProvider)
        .log(
          BetaEvent.telemetryVerified,
          parameters: const {'screen_name': 'diagnostics'},
        );

    setState(
      () => _lastAction =
          'Event ${BetaEvent.telemetryVerified} dikirim ke Analytics.',
    );
  }

  Future<void> _recordNonFatalError() async {
    await ref
        .read(betaTelemetryProvider)
        .recordVerificationError(
          StateError('Verifikasi Crashlytics build beta'),
          StackTrace.current,
        );

    setState(() {
      _lastAction =
          'Error non-fatal dicatat. Laporan diunggah saat aplikasi '
          'dijalankan lagi, lalu tunggu pemrosesan dashboard.';
    });
  }

  void _crashApp() {
    setState(() => _lastAction = 'Crash fatal dikirim ke Crashlytics.');
    ref.read(betaTelemetryProvider).crashForVerification();
  }

  @override
  Widget build(BuildContext context) {
    final buildInfo = ref.watch(betaBuildInfoProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Diagnostik Beta')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: buildInfo.when(
                loading: () => const Text('Membaca informasi build...'),
                error: (error, _) =>
                    Text('Informasi build tidak terbaca: ${error.runtimeType}'),
                data: (info) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kandidat rilis',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    _infoRow('Paket', info.packageName),
                    _infoRow('Versi aplikasi', info.version),
                    _infoRow('Build number', info.buildNumber),
                    _infoRow(
                      'Mode build',
                      info.isReleaseMode ? 'release' : 'debug/profile',
                    ),
                    _infoRow(
                      'Telemetry',
                      info.isTelemetryEnabled
                          ? 'aktif (Crashlytics + Analytics)'
                          : 'nonaktif (mode debug / tanpa Firebase)',
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Aksi verifikasi',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _sendAnalyticsEvent,
                    child: const Text('Kirim event Analytics uji'),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.tonal(
                    onPressed: _recordNonFatalError,
                    child: const Text('Catat error non-fatal uji'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: _crashApp,
                    child: const Text('Crash fatal (perangkat uji saja)'),
                  ),
                  if (_lastAction != null) ...[
                    const SizedBox(height: 12),
                    Text(_lastAction!),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Batasan privasi',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Yang dikirim: nama event, sumber jawaban AI, dan nama '
                    'layar. Yang tidak dikirim: judul catatan, isi percakapan '
                    'AI, kunci API, email, NIM/NIK, nomor telepon, alamat, '
                    'maupun identifier perangkat.',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 130, child: Text(label)),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
