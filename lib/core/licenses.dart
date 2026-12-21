import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Mendaftarkan lisensi library JavaScript yang ikut dipaketkan sebagai aset,
/// supaya muncul di halaman "Lisensi open source" (bukan hanya paket Dart).
void registerBundledLicenses() {
  const bundled = <(String, String)>[
    ('epub.js', 'assets/licenses/epubjs.txt'),
    ('JSZip', 'assets/licenses/jszip.txt'),
  ];

  for (final (name, asset) in bundled) {
    LicenseRegistry.addLicense(() async* {
      final text = await rootBundle.loadString(asset);
      yield LicenseEntryWithLineBreaks(<String>[name], text);
    });
  }
}
