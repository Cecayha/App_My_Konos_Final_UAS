// ============================================================================
// FILE: lib/produk/produk_model.dart
// RUJUKAN MATERI KULIAH: Pertemuan 11 - Networking & API Integration (Slide 14: Class Model)
//
// Menggunakan yang tidak tertera di materi kuliah:
// 1. Code: `fromJson(..., {isLikedByDevice, isWishlistedByDevice})`
//    - Manfaatnya: Menggabungkan data produk dari server dengan status like & wishlist
//      milik perangkat ini tanpa membuat model terpisah.
//    - Digunakan di code ini untuk: Dipanggil oleh ApiService.fetchProducts().
// 2. Code: `toJson()` dan `ValueNotifier<int> cartCountNotifier`
//    - Manfaatnya: toJson untuk cache keranjang; notifier agar badge keranjang
//      di bottom navigation langsung berubah tanpa pindah tab.
//    - Digunakan di code ini untuk: LocalStorageService.saveCart() & MainNavigation.
// 3. Code: getter `namaLengkap` dan fungsi `formatHargaWeb()`
//    - Manfaatnya: Nama & harga tampil dengan format yang sama seperti website resmi.
//    - Digunakan di code ini untuk: Kartu produk, detail, keranjang, dan checkout.
// ============================================================================

// (tambahan) foundation: ValueNotifier untuk badge keranjang
import 'package:flutter/foundation.dart';

class ProdukParfum {
  final String id;
  final String nama;
  final int harga;
  final String gambar;
  final String ukuran;
  final String kategori;
  final String deskripsi;
  final int stok;
  int likes;
  final String topNotes;
  final String middleNotes;
  final String baseNotes;
  bool isLiked; // status like perangkat ini
  bool isFavorite; // status wishlist perangkat ini

  ProdukParfum({
    required this.id,
    required this.nama,
    required this.harga,
    required this.gambar,
    required this.ukuran,
    required this.kategori,
    required this.deskripsi,
    required this.stok,
    required this.likes,
    required this.topNotes,
    required this.middleNotes,
    required this.baseNotes,
    this.isLiked = false,
    this.isFavorite = false,
  });

  // Contoh: "Mykonos Imperium" + 100ml -> "Mykonos - Imperium Extrait de Parfum 100ml"
  String get namaLengkap {
    final n = nama.replaceFirst(RegExp(r'^Mykonos\s+'), 'Mykonos - ');
    return '$n Extrait de Parfum $ukuran';
  }

  static int _toInt(dynamic v, [int def = 0]) {
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? def;
  }

  factory ProdukParfum.fromJson(
      Map<String, dynamic> json, {
        bool isLikedByDevice = false,
        bool isWishlistedByDevice = false,
      }) {
    return ProdukParfum(
      id: json['id'].toString(),
      nama: json['nama']?.toString() ?? '',
      harga: _toInt(json['harga']),
      gambar: json['gambar']?.toString() ?? '',
      ukuran: json['ukuran']?.toString() ?? '50ml',
      kategori: json['kategori']?.toString() ?? 'Semua',
      deskripsi: json['deskripsi']?.toString() ?? '-',
      stok: _toInt(json['stok']),
      likes: _toInt(json['likes'] ?? json['like_count']),
      topNotes: json['top_notes']?.toString() ?? '-',
      middleNotes: json['middle_notes']?.toString() ?? '-',
      baseNotes: json['base_notes']?.toString() ?? '-',
      isLiked: isLikedByDevice,
      isFavorite: isWishlistedByDevice,
    );
  }

  factory ProdukParfum.fromMap(Map<String, dynamic> map) => ProdukParfum.fromJson(map);

  Map<String, dynamic> toJson() => {
    'id': id,
    'nama': nama,
    'harga': harga,
    'gambar': gambar,
    'ukuran': ukuran,
    'kategori': kategori,
    'deskripsi': deskripsi,
    'stok': stok,
    'likes': likes,
    'top_notes': topNotes,
    'middle_notes': middleNotes,
    'base_notes': baseNotes,
  };
}

// Data global. Keranjang SENGAJA kosong (2 item contoh bawaan UTS sudah dihapus).
List<ProdukParfum> daftarProdukParfum = [];
List<Map<String, dynamic>> keranjangBelanja = [];

final ValueNotifier<int> cartCountNotifier = ValueNotifier<int>(0);

void refreshCartCount() {
  cartCountNotifier.value =
      keranjangBelanja.fold<int>(0, (s, i) => s + (i['jumlah'] as int));
}

String formatRupiah(int value) {
  final str = value.toString();
  final buffer = StringBuffer();
  for (int i = 0; i < str.length; i++) {
    final sisa = str.length - i;
    buffer.write(str[i]);
    if (sisa > 1 && sisa % 3 == 1) buffer.write('.');
  }
  return 'Rp $buffer';
}

// Format harga seperti website: "Rp 449.000,00"
String formatHargaWeb(int value) => '${formatRupiah(value)},00';