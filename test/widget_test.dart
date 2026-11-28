// ============================================================================
// FILE: test/widget_test.dart
//
// Menggunakan yang tidak tertera di materi kuliah:
// 1. Code: package `flutter_test` (`test`, `expect`)
//    - Manfaatnya: Menguji logika murni (tanpa tampilan dan tanpa internet) secara otomatis
//      sehingga kebenaran perhitungan dapat dibuktikan.
//    - Digunakan di code ini untuk: Menguji format rupiah, perhitungan ongkir, dan nama produk.
// ============================================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:uasappmykonos/produk/produk_model.dart';
import 'package:uasappmykonos/services/shipping_service.dart';

void main() {
  test('formatRupiah memakai pemisah ribuan', () {
    expect(formatRupiah(799000), 'Rp 799.000');
    expect(formatHargaWeb(449000), 'Rp 449.000,00');
  });

  test('namaLengkap mengikuti format website Mykonos', () {
    final p = ProdukParfum.fromJson({
      'id': 1,
      'nama': 'Mykonos Imperium',
      'harga': 799000,
      'ukuran': '100ml',
    });
    expect(p.namaLengkap, 'Mykonos - Imperium Extrait de Parfum 100ml');
  });

  test('ongkir dihitung dari jarak dan dibulatkan ke atas per Rp 500', () {
    expect(ShippingService.hitungOngkir('Reguler', 10), 19000);
    expect(ShippingService.hitungOngkir('Express', 10), 32000);
    expect(ShippingService.hitungOngkir('Reguler', 10.2), 19500);
  });

  test('Same Day hanya tersedia sampai 40 km', () {
    expect(ShippingService.tersedia('Same Day', 40), true);
    expect(ShippingService.tersedia('Same Day', 41), false);
  });

  test('formatDurasi', () {
    expect(ShippingService.formatDurasi(45), '45 menit');
    expect(ShippingService.formatDurasi(125), '2 jam 5 mnt');
  });
}