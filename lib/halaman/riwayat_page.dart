// ============================================================================
// FILE: lib/halaman/riwayat_page.dart
// RUJUKAN MATERI KULIAH: Pertemuan 11 - Networking & API Integration (FutureBuilder + Service)
//
// Menggunakan yang tidak tertera di materi kuliah:
// 1. Code: `ApiService().fetchOrders(deviceId)` dan `ApiService().markOrderCompleted(id)`
// 2. Manfaatnya: Membaca & mengubah status pesanan langsung dari database cloud (Supabase),
//    sehingga data tersimpan di server, bukan hanya di perangkat.
// 3. Digunakan di file ini untuk: Menampilkan riwayat pesanan, tombol "Pesanan Selesai",
//    serta tombol "Lacak Pengiriman" yang membuka TrackingPage (API rute).
// ============================================================================

import 'package:flutter/material.dart';
import '../main.dart'; // currentDeviceId
import '../produk/pesanan_model.dart';
import '../produk/produk_model.dart';
import '../services/api_service.dart';
import '../tema/mykonos_tema.dart';
import '../widgets/gambar_produk.dart';
import 'tracking_page.dart';

class RiwayatPage extends StatefulWidget {
  const RiwayatPage({super.key});

  @override
  State<RiwayatPage> createState() => _RiwayatPageState();
}

class _RiwayatPageState extends State<RiwayatPage> {
  final ApiService _api = ApiService();
  late Future<List<Pesanan>> _futurePesanan;

  @override
  void initState() {
    super.initState();
    _futurePesanan = _api.fetchOrders(currentDeviceId);
  }

  void _muatRiwayat() {
    setState(() {
      _futurePesanan = _api.fetchOrders(currentDeviceId);
    });
  }

  // Item pesanan tidak menyimpan gambar, jadi dicari dari katalog lewat productId
  String _gambarItem(String productId) {
    final idx = daftarProdukParfum.indexWhere((p) => p.id == productId);
    return idx == -1 ? '' : daftarProdukParfum[idx].gambar;
  }

  String _formatTanggal(String raw) {
    final d = DateTime.tryParse(raw)?.toLocal();
    if (d == null) return raw;
    String dua(int n) => n.toString().padLeft(2, '0');
    return '${dua(d.day)}-${dua(d.month)}-${d.year} ${dua(d.hour)}:${dua(d.minute)}';
  }

  Future<void> _konfirmasiPesananSelesai(Pesanan pesanan) async {
    final bool? setuju = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        title: const Text("Konfirmasi Penerimaan",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        content: const Text("Apakah paket parfum Mykonos sudah kamu terima dengan baik?",
            style: TextStyle(fontSize: 12)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Belum")),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("YA, SELESAI"),
          ),
        ],
      ),
    );

    if (setuju != true) return;

    try {
      await _api.markOrderCompleted(pesanan.id);
      if (!mounted) return;
      _muatRiwayat();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Status pesanan diperbarui menjadi Selesai! ✨"),
          backgroundColor: MK.sukses,
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("$e"), backgroundColor: MK.sale),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('RIWAYAT PESANAN')),
      body: FutureBuilder<List<Pesanan>>(
        future: _futurePesanan,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.wifi_off_rounded, size: 56, color: context.teksRedup),
                    const SizedBox(height: 10),
                    Text("${snapshot.error}",
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: context.teksRedup)),
                    const SizedBox(height: 12),
                    ElevatedButton(onPressed: _muatRiwayat, child: const Text("COBA LAGI")),
                  ],
                ),
              ),
            );
          }

          final daftarPesanan = snapshot.data ?? [];

          if (daftarPesanan.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.receipt_long_outlined, size: 60, color: context.teksRedup),
                  const SizedBox(height: 12),
                  const Text("Belum Ada Riwayat Pesanan",
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 4),
                  Text("Transaksi yang sudah kamu bayar akan tercatat di sini.",
                      style: TextStyle(fontSize: 12, color: context.teksRedup)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: daftarPesanan.length,
            itemBuilder: (context, index) {
              final pesanan = daftarPesanan[index];
              final bool sudahSelesai = pesanan.status == "Selesai";

              return Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  border: Border.all(color: context.garis),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header ID & status
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(pesanan.id,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700, fontSize: 12)),
                              Text(_formatTanggal(pesanan.createdAt),
                                  style: TextStyle(fontSize: 10, color: context.teksRedup)),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: sudahSelesai ? MK.sukses : context.tombol,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            pesanan.status,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: sudahSelesai ? Colors.white : context.teksTombol,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Divider(height: 20, color: context.garis),

                    // Daftar item
                    ...pesanan.items.map((item) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            GambarProduk(
                              url: _gambarItem(item.productId),
                              width: 40,
                              height: 40,
                              borderRadius: BorderRadius.circular(2),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item.namaProduk,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600, fontSize: 12)),
                                  Text("${item.jumlah}x • ${formatRupiah(item.harga)}",
                                      style: TextStyle(
                                          fontSize: 11, color: context.teksRedup)),
                                ],
                              ),
                            ),
                            Text(formatRupiah(item.harga * item.jumlah),
                                style: const TextStyle(
                                    fontSize: 11, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      );
                    }),
                    Divider(height: 16, color: context.garis),

                    // Info pengiriman & pembayaran
                    Text("Penerima: ${pesanan.namaPenerima} (${pesanan.noTelepon})",
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text("Alamat: ${pesanan.alamatPengiriman}",
                        style: TextStyle(fontSize: 10, color: context.teksRedup)),
                    const SizedBox(height: 2),
                    Text(
                        "Kurir: ${pesanan.kurir} (${formatRupiah(pesanan.ongkir)}) • Kirim: ${pesanan.tanggalKirim}",
                        style: TextStyle(fontSize: 10, color: context.teksRedup)),
                    const SizedBox(height: 2),
                    Text("Pembayaran: ${pesanan.metodePembayaran}",
                        style: TextStyle(fontSize: 10, color: context.teksRedup)),
                    const SizedBox(height: 12),

                    // Total
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Total Bayar",
                            style: TextStyle(fontSize: 11, color: context.teksRedup)),
                        Text(formatRupiah(pesanan.totalHarga),
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 15)),
                      ],
                    ),

                    // Tombol aksi
                    if (!sudahSelesai) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) => TrackingPage(pesanan: pesanan)),
                              ),
                              icon: const Icon(Icons.location_searching_rounded, size: 16),
                              label: const Text("LACAK", style: TextStyle(fontSize: 11)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => _konfirmasiPesananSelesai(pesanan),
                              icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
                              label: const Text("PESANAN SELESAI",
                                  style: TextStyle(fontSize: 11)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}