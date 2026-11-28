// ============================================================================
// FILE: lib/widgets/notifikasi_atas.dart
//
// Menggunakan yang tidak tertera di materi kuliah:
// 1. Code: `Overlay.of(context)` dan `OverlayEntry`
//    - Manfaatnya: Menampilkan widget melayang di atas seluruh layar tanpa
//      mengubah struktur halaman (notifikasi gaya "toast" di bagian atas).
//    - Digunakan di code ini untuk: Notifikasi Like, Wishlist, dan Keranjang
//      yang dipakai bersama oleh Beranda dan Detail Produk.
// ============================================================================

import 'package:flutter/material.dart';

void tampilkanNotifikasiAtas(
    BuildContext context,
    String judul,
    String pesan, {
      bool isError = false,
    }) {
  final overlay = Overlay.of(context);
  late OverlayEntry entry;

  entry = OverlayEntry(
    builder: (ctx) => Positioned(
      top: MediaQuery.of(ctx).padding.top + 10,
      left: 16,
      right: 16,
      child: Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF2A2D34),
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [
              BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 4)),
            ],
          ),
          child: Row(
            children: [
              Icon(
                isError ? Icons.info_outline_rounded : Icons.check_circle_rounded,
                color: isError ? Colors.amber : const Color(0xFF66BB6A),
                size: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      judul,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      pesan,
                      style: const TextStyle(fontSize: 11, color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  overlay.insert(entry);
  Future.delayed(const Duration(seconds: 2), () {
    if (entry.mounted) entry.remove();
  });
}