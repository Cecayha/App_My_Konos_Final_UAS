// ============================================================================
// FILE: lib/admin/tab_pesanan.dart
// RUJUKAN MATERI KULIAH: Pertemuan 11 - Networking & API Integration (Model & ListView)
//
// Menggunakan yang tidak tertera di materi kuliah:
// 1. Code: Alur status pesanan 'Sedang Diproses' -> 'Dikirim' -> 'Selesai'
//    - Manfaatnya: Admin menggerakkan status pesanan selangkah demi selangkah, dan
//      pelanggan melihat perubahannya di Riwayat Pesanan.
//    - Digunakan di code ini untuk: Tombol "Ubah ke Dikirim / Selesai" tiap pesanan.
// 2. Code: Callback `onUbahStatus(orderId, statusBaru)`
//    - Manfaatnya: Pembaruan ke database dilakukan oleh halaman induk.
//    - Digunakan di code ini untuk: Memanggil ApiService().updateOrderStatus().
// ============================================================================

import 'package:flutter/material.dart';
import '../produk/pesanan_model.dart';
import '../produk/produk_model.dart';
import '../tema/mykonos_tema.dart';

class TabPesanan extends StatelessWidget {
  final List<Pesanan> pesananList;
  final Future<void> Function() onRefresh;
  final Future<void> Function(String orderId, String statusBaru) onUbahStatus;

  const TabPesanan({
    super.key,
    required this.pesananList,
    required this.onRefresh,
    required this.onUbahStatus,
  });

  @override
  Widget build(BuildContext context) {
    if (pesananList.isEmpty) {
      return const Center(child: Text('Belum ada pesanan masuk.'));
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: pesananList.length,
        itemBuilder: (ctx, i) {
          final order = pesananList[i];
          final String status = order.status;

          // Status berikutnya (null bila sudah Selesai)
          final String? nextStatus = status == 'Sedang Diproses'
              ? 'Dikirim'
              : (status == 'Dikirim' ? 'Selesai' : null);

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.kartu,
              border: Border.all(color: context.garis),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Order #${order.id}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      color: status == 'Selesai'
                          ? MK.sukses.withValues(alpha: 0.15)
                          : Colors.orange.withValues(alpha: 0.15),
                      child: Text(
                        status.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: status == 'Selesai'
                              ? MK.sukses
                              : Colors.orange.shade800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Penerima: ${order.namaPenerima} (${order.noTelepon})',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Alamat: ${order.alamatPengiriman}',
                  style: TextStyle(fontSize: 11, color: context.teksRedup),
                ),
                Text(
                  'Kurir: ${order.kurir} • Pembayaran: ${order.metodePembayaran}',
                  style: TextStyle(fontSize: 11, color: context.teksRedup),
                ),
                const Divider(height: 16),
                ...order.items.map(
                      (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${item.namaProduk} x${item.jumlah}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        Text(
                          formatRupiah(item.harga * item.jumlah),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total: ${formatRupiah(order.totalHarga)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    if (nextStatus != null)
                      ElevatedButton(
                        onPressed: () => onUbahStatus(order.id, nextStatus),
                        child: Text(
                          'Ubah ke $nextStatus',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}