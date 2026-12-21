import 'package:flutter_test/flutter_test.dart';
import 'package:reader_app/core/entitlement.dart';

void main() {
  test('pengguna baru bukan Pro dan fitur Pro terkunci', () {
    final service = EntitlementService();
    expect(service.isPro, isFalse);
    expect(service.has(ProFeature.cloudSync), isFalse);
  });

  test('status Pro mengaktifkan semua fitur', () {
    final service = EntitlementService()..debugSetPro(true);
    for (final feature in ProFeature.values) {
      expect(service.has(feature), isTrue);
    }
  });
}
