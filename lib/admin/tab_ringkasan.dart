// ============================================================================
// FILE: lib/admin/tab_ringkasan.dart
// RUJUKAN MATERI KULIAH: Pertemuan ... (isi sesuai slide Widget & Layout)
//
// Menggunakan yang tidak tertera di materi kuliah:
// 1. Code: `GridView.count` di dalam `ListView` (`shrinkWrap` + `NeverScrollableScrollPhysics`)
//    - Manfaatnya: Menampilkan kartu statistik berbentuk grid di dalam satu area yang
//      bisa digulir tanpa bentrok gulir.
//    - Digunakan di code ini untuk: 4 kartu ringkasan (omzet, pesanan, varian, stok menipis).
// 2. Code: `RefreshIndicator` dengan callback `onRefresh`
//    - Manfaatnya: Tarik ke bawah untuk memuat ulang data dari database.
//    - Digunakan di code ini untuk: Menyegarkan ringkasan toko.
// ============================================================================

import 'package:flutter/material.dart';
import '../produk/pesanan_model.dart';
import '../produk/produk_model.dart';
import '../tema/mykonos_tema.dart';

class TabRingkasan extends StatelessWidget {
  final List<ProdukParfum> produkList;
  final List<Pesanan> pesananList;
  final Future<void> Function() onRefresh;
  final void Function(ProdukParfum) onRestock;

  const TabRingkasan({
    super.key,
    required this.produkList,
    required this.pesananList,
    required this.onRefresh,
    required this.onRestock,
  });

  @override
  Widget build(BuildContext context) {
    int totalOmzet = 0;
    for (final o in pesananList) {
      totalOmzet += o.totalHarga;
    }

    final stokMenipis = produkList.where((p) => p.stok < 5).toList();

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.45,
            children: [
              _statCard(
                context,
                'Total Omzet',
                formatRupiah(totalOmzet),
                Icons.payments_outlined,
              ),
              _statCard(
                context,
                'Pesanan Masuk',
                '${pesananList.length} Order',
                Icons.shopping_bag_outlined,
              ),
              _statCard(
                context,
                'Total Varian',
                '${produkList.length} Parfum',
                Icons.inventory_2_outlined,
              ),
              _statCard(
                context,
                'Stok Menipis (<5)',
                '${stokMenipis.length} Produk',
                Icons.warning_amber_rounded,
                isWarning: stokMenipis.isNotEmpty,
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'PERINGATAN STOK MENIPIS (< 5 BOTOL)',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          if (stokMenipis.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.kartu,
                border: Border.all(color: context.garis),
              ),
              child: const Text(
                'Semua stok varian parfum dalam kondisi aman (>= 5 botol).',
                style: TextStyle(fontSize: 12),
              ),
            )
          else
            ...stokMenipis.map(
                  (p) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.kartu,
                  border: Border.all(color: MK.sale.withValues(alpha: 0.5)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.nama,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            p.stok == 0
                                ? 'SOLD OUT (0 botol)'
                                : 'Sisa ${p.stok} botol',
                            style: const TextStyle(
                              color: MK.sale,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton(
                      onPressed: () => onRestock(p),
                      child: const Text('Restock', style: TextStyle(fontSize: 11)),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _statCard(
      BuildContext context,
      String label,
      String nilai,
      IconData ikon, {
        bool isWarning = false,
      }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.kartu,
        border: Border.all(color: isWarning ? MK.sale : context.garis),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(ikon, size: 20, color: isWarning ? MK.sale : null),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                nilai,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: isWarning ? MK.sale : null,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(fontSize: 11, color: context.teksRedup),
              ),
            ],
          ),
        ],
      ),
    );
  }
}