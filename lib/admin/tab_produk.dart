// ============================================================================
// FILE: lib/admin/tab_produk.dart
// RUJUKAN MATERI KULIAH: Pertemuan ... (isi sesuai slide ListView & Button)
//
// Menggunakan yang tidak tertera di materi kuliah:
// 1. Code: Callback `onTambah`, `onEdit`, `onHapus` pada widget
//    - Manfaatnya: Widget hanya menampilkan daftar; keputusan simpan/hapus ke database
//      ditangani oleh halaman induk.
//    - Digunakan di code ini untuk: Tombol Tambah, Edit/Restock, dan Hapus tiap produk.
// 2. Code: `GambarProduk` (CachedNetworkImage / Image.asset)
//    - Manfaatnya: Gambar produk dari URL maupun aset lokal tampil dengan satu widget.
//    - Digunakan di code ini untuk: Foto kecil di daftar produk admin.
// ============================================================================

import 'package:flutter/material.dart';
import '../produk/produk_model.dart';
import '../tema/mykonos_tema.dart';
import '../widgets/gambar_produk.dart';

class TabProduk extends StatelessWidget {
  final List<ProdukParfum> produkList;
  final Future<void> Function() onRefresh;
  final VoidCallback onTambah;
  final void Function(ProdukParfum) onEdit;
  final void Function(ProdukParfum) onHapus;

  const TabProduk({
    super.key,
    required this.produkList,
    required this.onRefresh,
    required this.onTambah,
    required this.onEdit,
    required this.onHapus,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onTambah,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('TAMBAH VARIAN PARFUM BARU'),
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: onRefresh,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: produkList.length,
              itemBuilder: (ctx, i) {
                final p = produkList[i];
                final bool habis = p.stok <= 0;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: context.kartu,
                    border: Border.all(color: context.garis),
                  ),
                  child: Row(
                    children: [
                      GambarProduk(url: p.gambar, width: 54, height: 54),
                      const SizedBox(width: 12),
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
                              '${p.kategori} • ${p.ukuran} • ${formatRupiah(p.harga)}',
                              style: TextStyle(
                                fontSize: 11,
                                color: context.teksRedup,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              habis ? 'Stok: 0 (SOLD OUT)' : 'Stok: ${p.stok} botol',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: habis ? MK.sale : MK.sukses,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit & Restock',
                        icon: const Icon(Icons.edit_outlined, size: 20),
                        onPressed: () => onEdit(p),
                      ),
                      IconButton(
                        tooltip: 'Hapus Produk',
                        icon: const Icon(
                          Icons.delete_outline,
                          size: 20,
                          color: MK.sale,
                        ),
                        onPressed: () => onHapus(p),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}