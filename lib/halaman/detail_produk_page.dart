// ============================================================================
// FILE: lib/halaman/detail_produk_page.dart
// RUJUKAN MATERI KULIAH: Pertemuan 11 - Networking & API Integration
//
// Menggunakan yang tidak tertera di materi kuliah:
// 1. Kode yang digunakan: ApiService().toggleLike(), ApiService().syncWishlist(),
//    dan LocalStorageService().saveCart().
// 2. Manfaatnya: Menghubungkan Like Live & Wishlist ke database (per perangkat) dan
//    isi Keranjang ke memori lokal permanen.
// 3. Digunakan di file ini untuk: Menampilkan status Like Live & Stok, menyimpan
//    wishlist, serta memvalidasi batas stok sebelum masuk keranjang.
// ============================================================================

import 'package:flutter/material.dart';
import '../main.dart'; // currentDeviceId
import '../produk/produk_model.dart';
import '../services/api_service.dart';
import '../services/local_storage_service.dart';
import '../tema/mykonos_tema.dart';
import '../widgets/gambar_produk.dart';
import '../widgets/notifikasi_atas.dart';
import 'main_navigation.dart';
import 'dart:async';

class DetailProdukPage extends StatefulWidget {
  final ProdukParfum produk;
  const DetailProdukPage({super.key, required this.produk});

  @override
  State<DetailProdukPage> createState() => _DetailProdukPageState();
}

class _DetailProdukPageState extends State<DetailProdukPage> {
  final ApiService _apiService = ApiService();
  final LocalStorageService _storage = LocalStorageService();
  bool _isSyncingLike = false;
  StreamSubscription<Map<String, int>>? _likeSub;

  @override
  void initState() {
    super.initState();
    // Live Like: angka likes ikut berubah saat akun lain menekan like
    _likeSub = _apiService.streamLiveLikes().listen((counts) {
      final v = counts[widget.produk.id];
      if (v == null || !mounted) return;
      setState(() => widget.produk.likes = v);
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _likeSub?.cancel();
    super.dispose();
  }

  void _notif(String judul, String pesan, {bool isError = false}) =>
      tampilkanNotifikasiAtas(context, judul, pesan, isError: isError);

  Future<void> _toggleLikeDetail() async {
    if (_isSyncingLike) return;
    _isSyncingLike = true;

    final p = widget.produk;
    final bool sebelumnya = p.isLiked;
    final int likesLama = p.likes;

    setState(() {
      p.isLiked = !sebelumnya;
      p.likes = !sebelumnya ? p.likes + 1 : (p.likes > 0 ? p.likes - 1 : 0);
    });

    try {
      await _apiService.toggleLike(productId: p.id, deviceId: currentDeviceId);
      if (mounted) {
        _notif(p.isLiked ? "Produk Disukai!" : "Like Dibatalkan",
            "Total suka saat ini: ${p.likes} likes");
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          p.isLiked = sebelumnya;
          p.likes = likesLama;
        });
        _notif("Gagal Menyinkronkan Like", "Periksa koneksi internetmu.", isError: true);
      }
    } finally {
      _isSyncingLike = false;
    }
  }

  Future<void> _toggleWishlist() async {
    final p = widget.produk;
    final bool baru = !p.isFavorite;
    setState(() => p.isFavorite = baru);

    try {
      await _apiService.syncWishlist(
          productId: p.id, deviceId: currentDeviceId, isFavorite: baru);
      if (!mounted) return;
      _notif("Wishlist",
          baru ? "${p.nama} disimpan ke Wishlist ❤️" : "Dihapus dari Wishlist");
    } catch (e) {
      if (!mounted) return;
      setState(() => p.isFavorite = !baru);
      _notif("Gagal Menyimpan Wishlist", "Periksa koneksi internetmu.", isError: true);
    }
  }

  Future<void> _tambahKeKeranjang() async {
    final p = widget.produk;
    if (p.stok <= 0) {
      _notif("Stok Habis", "Varian ${p.nama} sedang tidak tersedia.", isError: true);
      return;
    }

    final int index = keranjangBelanja.indexWhere((item) => item['produk'].id == p.id);
    final int jumlahSaatIni = index != -1 ? (keranjangBelanja[index]['jumlah'] as int) : 0;

    if (jumlahSaatIni >= p.stok) {
      _notif("Batas Stok Tercapai", "Maksimal pembelian adalah ${p.stok} botol.",
          isError: true);
      return;
    }

    setState(() {
      if (index != -1) {
        keranjangBelanja[index]['jumlah'] += 1;
      } else {
        keranjangBelanja.add({"produk": p, "jumlah": 1, "dipilih": true});
      }
    });

    await _storage.saveCart(keranjangBelanja);
    if (!mounted) return;
    _notif("Berhasil Ditambahkan!", "${p.nama} dimasukkan ke Keranjang Belanja 🛒");
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.produk;
    final bool stokHabis = p.stok <= 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('DETAIL PRODUK'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: _toggleLikeDetail,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  border: Border.all(color: context.garis),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Icon(
                      p.isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      color: MK.sale,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text("${p.likes}",
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AspectRatio(
                    aspectRatio: 1,
                    child: Container(
                      color: context.abu,
                      child: GambarProduk(url: p.gambar, fit: BoxFit.cover),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('MYKONOS',
                            style: TextStyle(
                                fontSize: 11, letterSpacing: 3, color: context.teksRedup)),
                        const SizedBox(height: 6),
                        Text(p.namaLengkap,
                            style: const TextStyle(
                                fontSize: 21, fontWeight: FontWeight.w700, height: 1.2)),
                        const SizedBox(height: 10),
                        Text(formatHargaWeb(p.harga),
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                border: Border.all(color: context.garis),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(p.kategori, style: const TextStyle(fontSize: 10)),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              stokHabis ? "Sold out" : "Stok tersedia: ${p.stok} botol",
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: stokHabis ? MK.sale : MK.sukses,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Divider(color: context.garis),
                        const SizedBox(height: 8),
                        const Text("Description",
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                        const SizedBox(height: 6),
                        Text(p.deskripsi, style: const TextStyle(fontSize: 13, height: 1.5)),
                        const SizedBox(height: 20),
                        const Text("Pyramid Notes",
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                        const SizedBox(height: 8),
                        _baris("Top Notes", p.topNotes, Icons.wb_sunny_outlined),
                        _baris("Middle Notes", p.middleNotes, Icons.filter_vintage_outlined),
                        _baris("Base Notes", p.baseNotes, Icons.eco_outlined),
                        const SizedBox(height: 14),
                        Divider(color: context.garis),
                        _jaminan(Icons.card_giftcard_rounded, "Free Vial for Every Purchase"),
                        _jaminan(Icons.assignment_return_outlined, "Return within 7 days"),
                        _jaminan(Icons.pets_outlined, "No Animal Testing"),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Bar aksi bawah
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: context.kartu,
              border: Border(top: BorderSide(color: context.garis)),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  _kotakIkon(
                    p.isFavorite ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                    _toggleWishlist,
                  ),
                  const SizedBox(width: 10),
                  _kotakIkon(Icons.shopping_bag_outlined, () {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const MainNavigation(initialIndex: 2)),
                          (route) => false,
                    );
                  }),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: stokHabis ? null : _tambahKeKeranjang,
                      style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 15)),
                      child: Text(stokHabis ? "SOLD OUT" : "ADD TO CART"),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kotakIkon(IconData ikon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: context.tombol),
          borderRadius: BorderRadius.circular(2),
        ),
        child: Icon(ikon, size: 22),
      ),
    );
  }

  Widget _baris(String label, String nilai, IconData ikon) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.garis))),
      child: Row(
        children: [
          Icon(ikon, size: 18, color: context.teksRedup),
          const SizedBox(width: 12),
          SizedBox(
            width: 92,
            child: Text(label, style: TextStyle(fontSize: 12, color: context.teksRedup)),
          ),
          Expanded(
            child: Text(nilai,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _jaminan(IconData ikon, String teks) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Icon(ikon, size: 18),
        const SizedBox(width: 12),
        Text(teks, style: const TextStyle(fontSize: 12)),
      ],
    ),
  );
}