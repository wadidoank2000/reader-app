import 'package:flutter/material.dart';

import '../core/entitlement.dart';

class PaywallScreen extends StatelessWidget {
  const PaywallScreen({super.key, required this.entitlement});

  final EntitlementService entitlement;

  static const _benefits = <(IconData, String)>[
    (Icons.cloud_sync_outlined, 'Sinkronisasi antarperangkat'),
    (Icons.edit_note_outlined, 'Highlight, catatan, dan ekspor'),
    (Icons.insights_outlined, 'Statistik membaca'),
    (Icons.font_download_outlined, 'Font dan tema kustom'),
    (Icons.rss_feed_outlined, 'Katalog OPDS'),
    (Icons.all_inclusive, 'Perpustakaan tanpa batas'),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('LavReader Pro')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Buka semua fitur',
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 16),
              for (final (icon, text) in _benefits)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(icon, color: scheme.primary),
                  title: Text(text),
                ),
              const Spacer(),
              // TODO: tampilkan harga, periode, dan cara membatalkan dari
              // data toko (RevenueCat) sesuai aturan Apple dan Google.
              FilledButton(
                onPressed: null,
                child: const Text('Berlangganan (belum terhubung)'),
              ),
              TextButton(
                onPressed: null,
                child: const Text('Pulihkan pembelian'),
              ),
              if (const bool.fromEnvironment('dart.vm.product') == false)
                TextButton(
                  onPressed: () {
                    entitlement.debugSetPro(true);
                    Navigator.of(context).pop();
                  },
                  child: const Text('[Debug] Aktifkan Pro'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
