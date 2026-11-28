// ============================================================================
// FILE: lib/admin/tab_pelanggan.dart
// RUJUKAN MATERI KULIAH: Pertemuan ... (isi sesuai slide ListView & Model)
//
// Menggunakan yang tidak tertera di materi kuliah:
// 1. Code: Spread operator list `[..._produkList]` + `sort()` + `take(5)`
//    - Manfaatnya: Menyalin daftar lalu mengurutkannya tanpa mengubah daftar asli, dan
//      mengambil 5 teratas.
//    - Digunakan di code ini untuk: Daftar parfum terpopuler berdasarkan jumlah like
//      (acuan restock).
// 2. Code: Data statistik pelanggan (`jumlah_transaksi`, `total_belanja`) dari ApiService
//    - Manfaatnya: Admin melihat pelanggan terdaftar beserta riwayat belanjanya.
//    - Digunakan di code ini untuk: Daftar pelanggan terdaftar.
// ============================================================================

import 'package:flutter/material.dart';
import '../produk/produk_model.dart';
import '../tema/mykonos_tema.dart';

class TabPelanggan extends StatelessWidget {
  final List<ProdukParfum> produkList;
  final List<Map<String, dynamic>> pelangganList;
  final Future<void> Function() onRefresh;

  const TabPelanggan({
    super.key,
    required this.produkList,
    required this.pelangganList,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final populer = [...produkList]..sort((a, b) => b.likes.compareTo(a.likes));

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'PARFUM TERPOPULER (ACUAN RESTOCK)',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          ...populer.take(5).map(
                (p) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.kartu,
                border: Border.all(color: context.garis),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '${p.nama} (Stok: ${p.stok})',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      const Icon(Icons.favorite, size: 14, color: MK.sale),
                      const SizedBox(width: 4),
                      Text(
                        '${p.likes} likes',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'DAFTAR PELANGGAN TERDAFTAR (${pelangganList.length})',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          if (pelangganList.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.kartu,
                border: Border.all(color: context.garis),
              ),
              child: const Text(
                'Belum ada akun pelanggan terdaftar.',
                style: TextStyle(fontSize: 12),
              ),
            )
          else
            ...pelangganList.map((u) {
              final int jmlOrder = (u['jumlah_transaksi'] is int)
                  ? u['jumlah_transaksi'] as int
                  : int.tryParse(u['jumlah_transaksi'].toString()) ?? 0;
              final int totalBelanja = (u['total_belanja'] is int)
                  ? u['total_belanja'] as int
                  : int.tryParse(u['total_belanja'].toString()) ?? 0;

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.kartu,
                  border: Border.all(color: context.garis),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (u['nama'] ?? '-').toString(),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            '${u['email']} • ${u['no_telepon']}',
                            style: TextStyle(
                              fontSize: 11,
                              color: context.teksRedup,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${jmlOrder}x Order',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          formatRupiah(totalBelanja),
                          style: TextStyle(
                            fontSize: 11,
                            color: context.teksRedup,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}