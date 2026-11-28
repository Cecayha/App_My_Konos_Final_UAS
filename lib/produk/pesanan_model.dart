// ============================================================================
// FILE: lib/produk/pesanan_model.dart
// RUJUKAN MATERI KULIAH: Pertemuan 11 - Networking & API Integration (Slide 14: Class Model)
//
// Menggunakan yang tidak tertera di materi kuliah:
// 1. Code: Nested Model (`List<ItemPesanan> items`) dan `.map((e) => ItemPesanan.fromJson(e)).toList()`
//    - Manfaatnya: Merepresentasikan relasi satu-ke-banyak (1 transaksi pesanan memiliki
//      banyak item parfum) dalam struktur objek Dart yang rapi.
//    - Digunakan di code ini untuk: Menampilkan rincian parfum apa saja yang dibeli beserta
//      jumlahnya di dalam kartu halaman Riwayat Pesanan.
//
// 2. Code: `toJson()` -> `Map<String, dynamic> toJson()`
//    - Manfaatnya: Mengubah objek transaksi pesanan menjadi format JSON/Map yang sesuai
//      dengan nama kolom di tabel database `orders`.
//    - Digunakan di code ini untuk: Mengirim data checkout (nama penerima, no telepon, alamat,
//      kurir, tanggal kirim, metode bayar, dan total harga) ke database saat tombol Bayar diklik.
// ============================================================================

class ItemPesanan {
  final String productId;
  final String namaProduk;
  final int harga;
  final int jumlah;

  ItemPesanan({
    required this.productId,
    required this.namaProduk,
    required this.harga,
    required this.jumlah,
  });

  factory ItemPesanan.fromJson(Map<String, dynamic> json) {
    return ItemPesanan(
      productId: json['product_id'].toString(),
      namaProduk: json['nama_produk'] ?? '',
      harga: (json['harga'] is int)
          ? json['harga']
          : int.tryParse(json['harga'].toString()) ?? 0,
      jumlah: (json['jumlah'] is int)
          ? json['jumlah']
          : int.tryParse(json['jumlah'].toString()) ?? 1,
    );
  }

  Map<String, dynamic> toJson(String orderId) {
    return {
      'order_id': orderId,
      'product_id': productId,
      'nama_produk': namaProduk,
      'harga': harga,
      'jumlah': jumlah,
    };
  }
}

class Pesanan {
  final String id;
  final String deviceId;
  final String namaPenerima;
  final String noTelepon;
  final String alamatPengiriman;
  final String kurir;
  final int ongkir;
  final String tanggalKirim;
  final String metodePembayaran;
  final int totalHarga;
  String status; // 'Sedang Diproses' atau 'Selesai'
  final String createdAt;
  final List<ItemPesanan> items;

  Pesanan({
    required this.id,
    required this.deviceId,
    required this.namaPenerima,
    required this.noTelepon,
    required this.alamatPengiriman,
    required this.kurir,
    required this.ongkir,
    required this.tanggalKirim,
    required this.metodePembayaran,
    required this.totalHarga,
    this.status = 'Sedang Diproses',
    required this.createdAt,
    this.items = const [],
  });

  factory Pesanan.fromJson(Map<String, dynamic> json) {
    final rawItems = json['order_items'] as List<dynamic>? ?? [];
    return Pesanan(
      id: json['id'].toString(),
      deviceId: json['device_id'] ?? '',
      namaPenerima: json['nama_penerima'] ?? '',
      noTelepon: json['no_telepon'] ?? '',
      alamatPengiriman: json['alamat_pengiriman'] ?? '',
      kurir: json['kurir'] ?? 'Reguler',
      ongkir: (json['ongkir'] is int)
          ? json['ongkir']
          : int.tryParse(json['ongkir'].toString()) ?? 0,
      tanggalKirim: json['tanggal_kirim'] ?? '-',
      metodePembayaran: json['metode_pembayaran'] ?? '-',
      totalHarga: (json['total_harga'] is int)
          ? json['total_harga']
          : int.tryParse(json['total_harga'].toString()) ?? 0,
      status: json['status'] ?? 'Sedang Diproses',
      createdAt: json['created_at'] ?? '',
      items: rawItems.map((item) => ItemPesanan.fromJson(item)).toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'device_id': deviceId,
      'nama_penerima': namaPenerima,
      'no_telepon': noTelepon,
      'alamat_pengiriman': alamatPengiriman,
      'kurir': kurir,
      'ongkir': ongkir,
      'tanggal_kirim': tanggalKirim,
      'metode_pembayaran': metodePembayaran,
      'total_harga': totalHarga,
      'status': status,
    };
  }
}