import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import '../routes.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Campus Notify'),
        actions: [
          IconButton(
            onPressed: () {
              ref.read(authProvider.notifier).logout();
            },
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.notifications, size: 80),
            const SizedBox(height: 16),
            const Text(
              'Login berhasil',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text('Selamat datang di Campus Notify'),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => context.push(AppRoutes.notes),
              icon: const Icon(Icons.note),
              label: const Text('Buka Catatan'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => context.push(AppRoutes.ai),
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Asisten AI'),
            ),
            const SizedBox(height: 12),
            // Halaman verifikasi telemetry build beta (modul Minggu 14).
            TextButton.icon(
              onPressed: () => context.push(AppRoutes.betaDiagnostics),
              icon: const Icon(Icons.monitor_heart_outlined),
              label: const Text('Diagnostik Beta'),
            ),
          ],
        ),
      ),
    );
  }
}
