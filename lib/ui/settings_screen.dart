import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../core/entitlement.dart';
import '../data/library_store.dart';
import 'paywall_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.store,
    required this.entitlement,
  });

  final LibraryStore store;
  final EntitlementService entitlement;

  Future<PackageInfo> _info() => PackageInfo.fromPlatform();

  Future<void> _showLicenses(BuildContext context) async {
    final info = await _info();
    if (!context.mounted) return;
    showLicensePage(
      context: context,
      applicationName: 'LavReader',
      applicationVersion: info.version,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListenableBuilder(
        listenable: Listenable.merge([store, entitlement]),
        builder: (context, _) => ListView(
          children: [
            ListTile(
              leading: const Icon(Icons.workspace_premium_outlined),
              title: Text(entitlement.isPro ? 'LavReader Pro aktif' : 'LavReader Pro'),
              subtitle: Text(entitlement.isPro
                  ? 'Terima kasih sudah berlangganan.'
                  : 'Buka semua fitur lanjutan.'),
              onTap: entitlement.isPro
                  ? null
                  : () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => PaywallScreen(entitlement: entitlement),
                      )),
            ),
            ListTile(
              leading: const Icon(Icons.library_books_outlined),
              title: const Text('Buku di perpustakaan'),
              trailing: Text(
                entitlement.isPro
                    ? '${store.books.length}'
                    : '${store.books.length} / ${LibraryStore.freeBookLimit}',
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.description_outlined),
              title: const Text('Lisensi open source'),
              onTap: () => _showLicenses(context),
            ),
            FutureBuilder<PackageInfo>(
              future: _info(),
              builder: (context, snap) => ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('Tentang LavReader'),
                subtitle: Text(snap.hasData
                    ? 'Versi ${snap.data!.version} (${snap.data!.buildNumber})'
                    : 'Memuat...'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
