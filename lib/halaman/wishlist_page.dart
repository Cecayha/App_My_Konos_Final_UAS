// ============================================================================
// FILE: lib/halaman/wishlist_page.dart
// RUJUKAN MATERI KULIAH: Pertemuan 11 - Networking & API Integration
//
// Menggunakan yang tidak tertera di materi kuliah:
// 1. Kode yang digunakan: ApiService().syncWishlist() dan LocalStorageService().saveCart().
// 2. Manfaatnya: Menyimpan daftar Wishlist ke database (per perangkat) dan isi Keranjang
//    ke memori lokal sehingga tidak hilang saat aplikasi ditutup.
// 3. Digunakan di file ini untuk: Menghapus item dari Wishlist secara permanen serta
//    menambahkan parfum favorit ke Keranjang dengan validasi stok.
// ============================================================================

import 'package:flutter/material.dart';
import '../main.dart'; // currentDeviceId
import '../produk/produk_model.dart';
import '../services/api_service.dart';
import '../services/local_storage_service.dart';
import '../tema/mykonos_tema.dart';
import '../widgets/kartu_produk.dart';
import 'detail_produk_page.dart';

class WishlistPage extends StatefulWidget {
  const WishlistPage({super.key});

  @override
  State<WishlistPage> createState() => _WishlistPageState();
}

class _WishlistPageState extends State<WishlistPage> {
  final ApiService _api = ApiService();
  final LocalStorageService _storage = LocalStorageService();

  void _snack(String teks, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(teks),
        duration: const Duration(seconds: 1),
        backgroundColor: error ? MK.sale : context.tombol,
      ),
    );
  }

  Future<void> _hapusDariWishlist(ProdukParfum item) async {
    setState(() => item.isFavorite = false);
    try {
      await _api.syncWishlist(
          productId: item.id, deviceId: currentDeviceId, isFavorite: false);
    } catch (e) {
      if (!mounted) return;
      setState(() => item.isFavorite = true);
      _snack("Gagal menghapus dari wishlist. Periksa koneksi.", error: true);
    }
  }

  Future<void> _tambahKeKeranjang(ProdukParfum item) async {
    final int idx = keranjangBelanja.indexWhere((k) => k['produk'].id == item.id);
    final int jml = idx != -1 ? (keranjangBelanja[idx]['jumlah'] as int) : 0;

    if (jml >= item.stok) {
      _snack("Stok ${item.nama} maksimal ${item.stok} botol.", error: true);
      return;
    }

    setState(() {
      if (idx != -1) {
        keranjangBelanja[idx]['jumlah'] += 1;
      } else {
        keranjangBelanja.add({"produk": item, "jumlah": 1, "dipilih": true});
      }
    });

    await _storage.saveCart(keranjangBelanja);
    if (mounted) _snack("${item.nama} masuk ke keranjang! 🛒");
  }

  @override
  Widget build(BuildContext context) {
    final produkFavorit = daftarProdukParfum.where((p) => p.isFavorite).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('WISHLIST')),
      body: produkFavorit.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bookmark_border_rounded, size: 60, color: context.teksRedup),
            const SizedBox(height: 12),
            const Text("Belum Ada Produk Favorit",
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
            const SizedBox(height: 4),
            Text("Simpan parfum favoritmu dari halaman Detail Produk!",
                style: TextStyle(fontSize: 12, color: context.teksRedup)),
          ],
        ),
      )
          : GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.52,
          crossAxisSpacing: 14,
          mainAxisSpacing: 18,
        ),
        itemCount: produkFavorit.length,
        itemBuilder: (context, index) {
          final item = produkFavorit[index];
          return KartuProduk(
            produk: item,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => DetailProdukPage(produk: item)),
              ).then((_) => setState(() {}));
            },
            onTambah: () => _tambahKeKeranjang(item),
            pojokKanan: InkWell(
              onTap: () => _hapusDariWishlist(item),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: context.kartu.withValues(alpha: 0.92),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.bookmark_rounded, size: 16),
              ),
            ),
          );
        },
      ),
    );
  }
}