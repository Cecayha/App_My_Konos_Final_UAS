// ============================================================================
// FILE: lib/halaman/keranjang_page.dart
// RUJUKAN MATERI KULIAH: Pertemuan 10 - Data Persistence (SharedPreferences)
//
// Menggunakan yang tidak tertera di materi kuliah:
// 1. Kode yang digunakan: LocalStorageService().saveCart()
// 2. Manfaatnya: Menyimpan isi keranjang secara permanen di perangkat sehingga
//    tidak hilang saat aplikasi ditutup.
// 3. Digunakan di file ini untuk: Menyimpan setiap perubahan keranjang (centang,
//    tambah/kurang jumlah, hapus) serta validasi batas stok saat menambah jumlah.
// ============================================================================

import 'package:flutter/material.dart';
import '../produk/produk_model.dart';
import '../services/local_storage_service.dart';
import '../tema/mykonos_tema.dart';
import '../widgets/gambar_produk.dart';
import 'checkout_page.dart';

class KeranjangPage extends StatefulWidget {
  const KeranjangPage({super.key});

  @override
  State<KeranjangPage> createState() => _KeranjangPageState();
}

class _KeranjangPageState extends State<KeranjangPage> {
  final LocalStorageService _storage = LocalStorageService();

  // Setiap perubahan keranjang langsung disimpan (badge ikut update)
  void _simpan() => _storage.saveCart(keranjangBelanja);

  Widget _tombolJumlah(IconData ikon, VoidCallback onTap) => InkWell(
    onTap: onTap,
    child: Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(border: Border.all(color: context.garis)),
      child: Icon(ikon, size: 16),
    ),
  );

  @override
  Widget build(BuildContext context) {
    int totalHarga = 0;
    int totalItemDipilih = 0;
    for (final item in keranjangBelanja) {
      if (item['dipilih'] == true) {
        final ProdukParfum p = item['produk'];
        totalHarga += p.harga * (item['jumlah'] as int);
        totalItemDipilih += item['jumlah'] as int;
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('KERANJANG')),
      body: keranjangBelanja.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.shopping_bag_outlined, size: 60, color: context.teksRedup),
            const SizedBox(height: 12),
            const Text("Keranjangmu Masih Kosong",
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
            const SizedBox(height: 4),
            Text("Pilih parfum favoritmu di Beranda dulu ya!",
                style: TextStyle(fontSize: 12, color: context.teksRedup)),
          ],
        ),
      )
          : Column(
        children: [
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: keranjangBelanja.length,
              separatorBuilder: (_, __) => Divider(height: 24, color: context.garis),
              itemBuilder: (context, index) {
                final item = keranjangBelanja[index];
                final ProdukParfum produk = item['produk'];
                final int jumlah = item['jumlah'];
                final bool dipilih = item['dipilih'];

                return Row(
                  children: [
                    Checkbox(
                      value: dipilih,
                      onChanged: (val) {
                        setState(() => item['dipilih'] = val ?? false);
                        _simpan();
                      },
                    ),
                    GambarProduk(
                      url: produk.gambar,
                      width: 64,
                      height: 64,
                      borderRadius: BorderRadius.circular(2),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(produk.namaLengkap,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 12)),
                          const SizedBox(height: 4),
                          Text(formatHargaWeb(produk.harga),
                              style: TextStyle(fontSize: 12, color: context.teksRedup)),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              _tombolJumlah(
                                jumlah > 1 ? Icons.remove : Icons.delete_outline,
                                    () {
                                  setState(() {
                                    if (jumlah > 1) {
                                      item['jumlah'] = jumlah - 1;
                                    } else {
                                      keranjangBelanja.removeAt(index);
                                    }
                                  });
                                  _simpan();
                                },
                              ),
                              Container(
                                width: 36,
                                height: 30,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  border: Border.symmetric(
                                      horizontal: BorderSide(color: context.garis)),
                                ),
                                child: Text("$jumlah",
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700, fontSize: 12)),
                              ),
                              _tombolJumlah(Icons.add, () {
                                // Validasi stok
                                if (jumlah >= produk.stok) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                          "Stok ${produk.nama} maksimal ${produk.stok} botol."),
                                      duration: const Duration(seconds: 1),
                                      backgroundColor: MK.sale,
                                    ),
                                  );
                                  return;
                                }
                                setState(() => item['jumlah'] = jumlah + 1);
                                _simpan();
                              }),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Text(formatRupiah(produk.harga * jumlah),
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 12)),
                  ],
                );
              },
            ),
          ),

          // Ringkasan & tombol checkout
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.kartu,
              border: Border(top: BorderSide(color: context.garis)),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text("Total ($totalItemDipilih produk)",
                          style: TextStyle(fontSize: 11, color: context.teksRedup)),
                      Text(formatRupiah(totalHarga),
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w800)),
                    ],
                  ),
                  ElevatedButton(
                    onPressed: totalHarga > 0
                        ? () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const CheckoutPage()),
                      ).then((_) => setState(() {}));
                    }
                        : null,
                    style: ElevatedButton.styleFrom(
                      padding:
                      const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                    ),
                    child: const Text("CHECK OUT"),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}