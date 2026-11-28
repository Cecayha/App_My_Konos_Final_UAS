// ============================================================================
// FILE: lib/widgets/kartu_produk.dart
//
// Menggunakan yang tidak tertera di materi kuliah:
// 1. Code: Widget kustom `KartuProduk` dengan callback (VoidCallback)
//    - Manfaatnya: Satu kartu produk bergaya website Mykonos yang dipakai bersama oleh
//      Beranda dan Wishlist sehingga kode tidak diulang.
//    - Digunakan di code ini untuk: Kartu produk (gambar, nama, harga, badge Sold out,
//      tombol Add to cart).
// ============================================================================

import 'package:flutter/material.dart';
import '../produk/produk_model.dart';
import '../tema/mykonos_tema.dart';
import 'gambar_produk.dart';

class KartuProduk extends StatelessWidget {
  final ProdukParfum produk;
  final VoidCallback onTap;
  final VoidCallback onTambah;
  final VoidCallback? onDoubleTap;
  final VoidCallback? onLongPress;
  final Widget? pojokKanan;

  const KartuProduk({
    super.key,
    required this.produk,
    required this.onTap,
    required this.onTambah,
    this.onDoubleTap,
    this.onLongPress,
    this.pojokKanan,
  });

  @override
  Widget build(BuildContext context) {
    final bool habis = produk.stok <= 0;

    return GestureDetector(
      onTap: onTap,
      onDoubleTap: onDoubleTap,
      onLongPress: onLongPress,
      behavior: HitTestBehavior.opaque,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: Container(
                    color: context.abu,
                    child: GambarProduk(url: produk.gambar, fit: BoxFit.cover),
                  ),
                ),
                if (habis)
                  Positioned(
                    left: 8,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: MK.hitam,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Sold out',
                        style: TextStyle(
                            color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                if (pojokKanan != null) Positioned(right: 8, top: 8, child: pojokKanan!),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            produk.namaLengkap,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, height: 1.25),
          ),
          const SizedBox(height: 4),
          Text(
            formatHargaWeb(produk.harga),
            style: TextStyle(fontSize: 12, color: context.teksRedup),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 34,
            child: OutlinedButton(
              onPressed: habis ? null : onTambah,
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.zero,
                side: BorderSide(color: habis ? context.garis : context.tombol),
              ),
              child: Text(
                habis ? 'Sold out' : 'Add to cart',
                style: const TextStyle(fontSize: 11),
              ),
            ),
          ),
        ],
      ),
    );
  }
}