import 'package:flutter/foundation.dart';

/// Fitur yang dikunci di balik paket Pro.
enum ProFeature { cloudSync, notesExport, statistics, customFonts, opds }

/// Satu-satunya tempat yang menentukan apakah pengguna Pro.
///
/// Sekarang masih stub lokal. Saat integrasi pembayaran dibuat, ganti isinya
/// dengan RevenueCat (atau Google Play Billing / StoreKit) tanpa mengubah UI.
class EntitlementService extends ChangeNotifier {
  bool _isPro = false;

  bool get isPro => _isPro;

  bool has(ProFeature feature) => _isPro;

  /// Hanya untuk pengembangan. Hapus sebelum rilis.
  void debugSetPro(bool value) {
    _isPro = value;
    notifyListeners();
  }
}
