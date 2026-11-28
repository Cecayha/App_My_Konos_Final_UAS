// ============================================================================
// FILE: lib/admin/admin_form_produk.dart
// RUJUKAN MATERI KULIAH: Pertemuan 11 - Networking & API Integration (CRUD via Service)
//
// Menggunakan yang tidak tertera di materi kuliah:
// 1. Code: `showModalBottomSheet` + `StatefulBuilder`
//    - Manfaatnya: Form muncul dari bawah layar dan dropdown di dalamnya bisa berubah
//      tanpa membangun ulang halaman induk.
//    - Digunakan di code ini untuk: Form Tambah Produk dan Edit / Restock Produk.
// 2. Code: `ApiService().createProduct()` / `updateProduct()` / `deleteProduct()`
//    - Manfaatnya: Admin mengubah katalog langsung di database cloud (CRUD).
//    - Digunakan di code ini untuk: Tombol simpan dan konfirmasi hapus.
// 3. Code: Fungsi top-level dengan parameter callback `onSelesai`
//    - Manfaatnya: Form dipakai dari halaman mana pun; setelah selesai halaman induk
//      cukup memuat ulang datanya.
//    - Digunakan di code ini untuk: Memanggil `_muatSemuaData()` milik dashboard.
// ============================================================================

import 'package:flutter/material.dart';
import '../produk/produk_model.dart';
import '../services/api_service.dart';
import '../tema/mykonos_tema.dart';

// 10 kategori aroma (harus sama dengan kolom `kategori` di Supabase)
const List<String> kategoriMykonos = [
  'Luxury Oud',
  'Floral Sweet',
  'Woody Spicy',
  'Sensual Rose',
  'Warm Intense',
  'Fresh Citrus',
  'Gourmand Sweet',
  'Soft Musky',
  'Exotic Tropical',
  'Cute Floral',
];

// ==========================================================================
// MODAL TAMBAH / EDIT & RESTOCK PRODUK
// ==========================================================================
void bukaFormProduk(
    BuildContext context, {
      required ApiService api,
      required Future<void> Function() onSelesai,
      ProdukParfum? produk,
    }) {
  final bool isEdit = produk != null;
  final formKey = GlobalKey<FormState>();

  final namaC = TextEditingController(text: produk?.nama ?? '');
  String kategori = (produk != null && kategoriMykonos.contains(produk.kategori))
      ? produk.kategori
      : kategoriMykonos.first;
  final hargaC = TextEditingController(text: produk?.harga.toString() ?? '');
  String ukuran = (produk?.ukuran == '100ml') ? '100ml' : '50ml';
  final stokC = TextEditingController(text: produk?.stok.toString() ?? '10');
  final gambarC = TextEditingController(text: produk?.gambar ?? '');
  final deskripsiC = TextEditingController(text: produk?.deskripsi ?? '');
  final topC = TextEditingController(text: produk?.topNotes ?? '');
  final midC = TextEditingController(text: produk?.middleNotes ?? '');
  final baseC = TextEditingController(text: produk?.baseNotes ?? '');

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) => Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isEdit ? 'EDIT / RESTOCK PRODUK' : 'TAMBAH PRODUK BARU',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: namaC,
                  decoration: const InputDecoration(labelText: 'Nama Parfum'),
                  validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: kategori,
                  decoration: const InputDecoration(labelText: 'Kategori Aroma'),
                  items: kategoriMykonos
                      .map((k) => DropdownMenuItem(value: k, child: Text(k)))
                      .toList(),
                  onChanged: (val) =>
                      setModalState(() => kategori = val ?? kategori),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: hargaC,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Harga (Rp)'),
                        validator: (v) =>
                        int.tryParse(v ?? '') == null ? 'Angka' : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: ukuran,
                        decoration: const InputDecoration(labelText: 'Ukuran'),
                        items: const [
                          DropdownMenuItem(value: '50ml', child: Text('50ml')),
                          DropdownMenuItem(value: '100ml', child: Text('100ml')),
                        ],
                        onChanged: (val) =>
                            setModalState(() => ukuran = val ?? '50ml'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: stokC,
                        keyboardType: TextInputType.number,
                        decoration:
                        const InputDecoration(labelText: 'Stok (Botol)'),
                        validator: (v) =>
                        int.tryParse(v ?? '') == null ? 'Angka' : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: gambarC,
                  decoration: const InputDecoration(
                    labelText: 'Gambar (mis. assets/images/imperium.jpg atau URL)',
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: topC,
                  decoration: const InputDecoration(labelText: 'Top Notes'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: midC,
                  decoration: const InputDecoration(labelText: 'Middle Notes'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: baseC,
                  decoration: const InputDecoration(labelText: 'Base Notes'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: deskripsiC,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Deskripsi'),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    final payload = <String, dynamic>{
                      'nama': namaC.text.trim(),
                      'kategori': kategori,
                      'harga': int.parse(hargaC.text.trim()),
                      'ukuran': ukuran,
                      'stok': int.parse(stokC.text.trim()),
                      'gambar': gambarC.text.trim(),
                      'deskripsi': deskripsiC.text.trim(),
                      'top_notes': topC.text.trim(),
                      'middle_notes': midC.text.trim(),
                      'base_notes': baseC.text.trim(),
                    };

                    try {
                      if (produk != null) {
                        await api.updateProduct(produk.id, payload);
                      } else {
                        payload['likes'] = 0;
                        await api.createProduct(payload);
                      }
                      if (ctx.mounted) Navigator.pop(ctx);
                      await onSelesai();
                    } catch (e) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Gagal menyimpan produk: $e'),
                          backgroundColor: MK.sale,
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: Text(isEdit ? 'SIMPAN PERUBAHAN' : 'TAMBAH PRODUK'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

// ==========================================================================
// KONFIRMASI HAPUS PRODUK
// ==========================================================================
Future<void> konfirmasiHapusProduk(
    BuildContext context, {
      required ApiService api,
      required ProdukParfum produk,
      required Future<void> Function() onSelesai,
    }) async {
  final bool? yakin = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Hapus Varian Parfum?'),
      content: Text('Varian "${produk.nama}" akan dihapus permanen dari katalog.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: MK.sale),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );

  if (yakin == true) {
    await api.deleteProduct(produk.id);
    await onSelesai();
  }
}