// ============================================================================
// FILE: lib/halaman/checkout_page.dart
// RUJUKAN MATERI KULIAH: Pertemuan 11 - Networking & API Integration
//
// Menggunakan yang tidak tertera di materi kuliah:
// 1. Code: `ShippingService().hitungRute()` (REST API Nominatim + OSRM lewat package http)
//    - Manfaatnya: Menghitung jarak, waktu tempuh, dan rute pengiriman dari gudang ke
//      alamat penerima secara nyata, lalu ongkir dihitung otomatis dari jaraknya.
//    - Digunakan di code ini untuk: Tombol "Hitung Jarak & Ongkir", peta rute, dan
//      ongkir per kurir.
// 2. Code: `Form` + `TextFormField(validator)` dan `GlobalKey<FormState>`
//    - Manfaatnya: Validasi banyak input sekaligus sebelum data dikirim.
//    - Digunakan di code ini untuk: Validasi Nama, No. Telepon, dan Alamat penerima.
// 3. Code: `RadioListTile`, `DropdownButtonFormField`, dan `showDatePicker`
//    - Manfaatnya: Komponen input Radio, Spinner, dan Picker bawaan Flutter.
//    - Digunakan di code ini untuk: Metode pembayaran, pilihan kurir, dan tanggal kirim.
// 4. Code: `ApiService().createOrder(pesanan)`
//    - Manfaatnya: Menyimpan transaksi ke tabel `orders` & `order_items` di Supabase.
//    - Digunakan di code ini untuk: Aksi tombol "Bayar Sekarang".
// ============================================================================

import 'package:flutter/material.dart';
import '../main.dart'; // currentDeviceId
import '../produk/pesanan_model.dart';
import '../produk/produk_model.dart';
import '../services/api_service.dart';
import '../services/local_storage_service.dart';
import '../services/shipping_service.dart';
import '../tema/mykonos_tema.dart';
import '../widgets/gambar_produk.dart';
import '../widgets/peta_rute.dart';
import 'main_navigation.dart';

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final ApiService _api = ApiService();
  final LocalStorageService _storage = LocalStorageService();
  final ShippingService _shipping = ShippingService();
  final _formKey = GlobalKey<FormState>();

  final _namaC = TextEditingController();
  final _hpC = TextEditingController();
  final _alamatC = TextEditingController();

  // Website menyatakan "No Cash On Delivery", jadi COD diganti QRIS
  static const List<String> _metodeList = [
    "E-Wallet (GoPay/OVO/Dana)",
    "Transfer Bank (BCA/Mandiri)",
    "QRIS (Semua Aplikasi Pembayaran)",
  ];

  String _kurir = 'Reguler';
  String _metode = _metodeList.first;
  DateTime? _tanggalKirim;
  bool _isLoading = false;

  // Hasil API jarak
  InfoPengiriman? _info;
  bool _loadingJarak = false;
  String? _errorJarak;

  @override
  void initState() {
    super.initState();
    _isiOtomatis();
  }

  @override
  void dispose() {
    _namaC.dispose();
    _hpC.dispose();
    _alamatC.dispose();
    super.dispose();
  }

  // Autofill dari profil yang tersimpan di SharedPreferences
  Future<void> _isiOtomatis() async {
    final p = await _storage.getUserProfile();
    if (!mounted) return;
    setState(() {
      _namaC.text = p['nama'] ?? '';
      _hpC.text = p['telepon'] ?? '';
      _alamatC.text = p['alamat'] ?? '';
    });
  }

  int get _ongkir =>
      _info == null ? 0 : ShippingService.hitungOngkir(_kurir, _info!.jarakKm);

  int _subtotal(List<Map<String, dynamic>> items) {
    int s = 0;
    for (final item in items) {
      final ProdukParfum p = item['produk'];
      s += p.harga * (item['jumlah'] as int);
    }
    return s;
  }

  String _dua(int n) => n.toString().padLeft(2, '0');
  String _formatTanggal(DateTime d) => '${_dua(d.day)}-${_dua(d.month)}-${d.year}';
  DateTime get _hariIni {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  void _snack(String teks, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(teks),
        backgroundColor: error ? MK.sale : context.tombol,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // Memanggil API Nominatim + OSRM
  Future<void> _hitungJarak() async {
    FocusScope.of(context).unfocus();
    if (_alamatC.text.trim().length < 10) {
      _snack("Isi alamat lengkap dulu (minimal 10 karakter).", error: true);
      return;
    }
    setState(() {
      _loadingJarak = true;
      _errorJarak = null;
    });
    try {
      final info = await _shipping.hitungRute(_alamatC.text.trim());
      if (!mounted) return;
      setState(() {
        _info = info;
        _loadingJarak = false;
        if (!ShippingService.tersedia(_kurir, info.jarakKm)) _kurir = 'Reguler';
        if (_kurir == 'Same Day') _tanggalKirim = _hariIni;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingJarak = false;
        _errorJarak = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _pilihTanggal() async {
    if (_kurir == 'Same Day') {
      _snack("Kurir Same Day hanya untuk pengiriman hari ini.", error: true);
      return;
    }
    final hasil = await showDatePicker(
      context: context,
      initialDate: (_tanggalKirim != null && !_tanggalKirim!.isBefore(_hariIni))
          ? _tanggalKirim!
          : _hariIni,
      firstDate: _hariIni,
      lastDate: _hariIni.add(const Duration(days: 30)),
      helpText: 'Pilih Tanggal Pengiriman',
    );
    if (hasil != null) setState(() => _tanggalKirim = hasil);
  }

  Future<void> _bayar() async {
    final itemDipilih =
    keranjangBelanja.where((item) => item['dipilih'] == true).toList();

    if (itemDipilih.isEmpty) {
      _snack("Tidak ada produk yang dipilih.", error: true);
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    // Jarak wajib dihitung dulu agar ongkir valid
    if (_info == null) {
      await _hitungJarak();
      if (_info == null) {
        _snack("Jarak pengiriman belum bisa dihitung. Periksa alamat & koneksi.",
            error: true);
        return;
      }
    }
    if (_tanggalKirim == null) {
      _snack("Pilih tanggal pengiriman dulu ya.", error: true);
      return;
    }

    setState(() => _isLoading = true);

    final int subtotal = _subtotal(itemDipilih);
    final int ongkir = _ongkir;

    final pesanan = Pesanan(
      id: 'MYK-${DateTime.now().millisecondsSinceEpoch}',
      deviceId: currentDeviceId,
      namaPenerima: _namaC.text.trim(),
      noTelepon: _hpC.text.trim(),
      alamatPengiriman: _alamatC.text.trim(),
      kurir: _kurir,
      ongkir: ongkir,
      tanggalKirim: _formatTanggal(_tanggalKirim!),
      metodePembayaran: _metode,
      totalHarga: subtotal + ongkir,
      createdAt: DateTime.now().toIso8601String(),
      items: itemDipilih.map((e) {
        final ProdukParfum p = e['produk'];
        return ItemPesanan(
          productId: p.id,
          namaProduk: p.nama,
          harga: p.harga,
          jumlah: e['jumlah'] as int,
        );
      }).toList(),
    );

    try {
      final sesi = await _storage.getUserSession();
      await _api.createOrder(pesanan, userId: sesi?['user_id']?.toString());

      keranjangBelanja.removeWhere((i) => i['dipilih'] == true);
      await _storage.saveCart(keranjangBelanja);

      if (!mounted) return;
      setState(() => _isLoading = false);

      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          title: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: MK.sukses, size: 26),
              SizedBox(width: 8),
              Text("Pesanan Berhasil!",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ],
          ),
          content: const Text(
            "Terima kasih telah berbelanja di Mykonos Official Store. "
                "Lacak pengirimanmu di menu Akun > Riwayat Pesanan Saya.",
            style: TextStyle(fontSize: 12),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("OK")),
          ],
        ),
      );

      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const MainNavigation(initialIndex: 0)),
            (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _snack(e.toString().replaceFirst('Exception: ', ''), error: true);
    }
  }

  Widget _judul(String teks) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(teks.toUpperCase(),
        style: const TextStyle(
            fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 1.5)),
  );

  Widget _stat(String label, String nilai) => Column(
    children: [
      Text(label, style: TextStyle(fontSize: 10, color: context.teksRedup)),
      const SizedBox(height: 2),
      Text(nilai, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
    ],
  );

  Widget _kotakJarak() {
    if (_loadingJarak) {
      return const Row(
        children: [
          SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
          SizedBox(width: 10),
          Expanded(
            child: Text("Menghubungi API peta & rute...", style: TextStyle(fontSize: 12)),
          ),
        ],
      );
    }
    if (_errorJarak != null) {
      return Text(_errorJarak!, style: const TextStyle(color: MK.sale, fontSize: 12));
    }
    if (_info == null) {
      return Text(
        "Tekan tombol di atas untuk menghitung jarak & ongkir otomatis dari alamat penerima.",
        style: TextStyle(fontSize: 11, color: context.teksRedup),
      );
    }
    final i = _info!;
    return Column(
      children: [
        PetaRute(rute: i.rute, asal: i.asal, tujuan: i.tujuan, tinggi: 190),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _stat("Jarak", "${i.jarakKm.toStringAsFixed(1)} km"),
            _stat("Waktu tempuh", ShippingService.formatDurasi(i.durasiMenit)),
            _stat("Ongkir ($_kurir)", formatRupiah(_ongkir)),
          ],
        ),
        if (i.estimasi)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              "*Server rute sedang sibuk, jarak berupa perkiraan garis lurus.",
              style: TextStyle(fontSize: 10, color: context.teksRedup),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final itemDipilih =
    keranjangBelanja.where((item) => item['dipilih'] == true).toList();
    final int subtotal = _subtotal(itemDipilih);
    final int ongkir = _ongkir;

    InputDecoration dekor(String label, IconData ikon) => InputDecoration(
      labelText: label,
      prefixIcon: Icon(ikon, size: 18),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('CHECK OUT')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ---------------- DATA PENERIMA ----------------
              _judul("Data Penerima"),
              TextFormField(
                controller: _namaC,
                decoration: dekor("Nama Penerima", Icons.person_outline),
                validator: (v) =>
                (v == null || v.trim().isEmpty) ? "Nama wajib diisi" : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _hpC,
                keyboardType: TextInputType.phone,
                decoration: dekor("No. Telepon", Icons.phone_outlined),
                validator: (v) {
                  final digits = (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');
                  if (digits.length < 10 || digits.length > 14) {
                    return "Nomor telepon tidak valid (10-14 digit)";
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _alamatC,
                maxLines: 3,
                decoration: dekor("Alamat Lengkap", Icons.location_on_outlined),
                onChanged: (_) {
                  if (_info != null) setState(() => _info = null); // alamat berubah
                },
                validator: (v) => (v == null || v.trim().length < 10)
                    ? "Alamat minimal 10 karakter"
                    : null,
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _loadingJarak ? null : _hitungJarak,
                  icon: const Icon(Icons.route_rounded, size: 18),
                  label: const Text("HITUNG JARAK & ONGKIR"),
                  style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 13)),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(color: context.garis),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: _kotakJarak(),
              ),
              const SizedBox(height: 22),

              // ---------------- ITEM ----------------
              _judul("Item Yang Dibeli"),
              ...itemDipilih.map((item) {
                final ProdukParfum p = item['produk'];
                final int jumlah = item['jumlah'];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      GambarProduk(
                        url: p.gambar,
                        width: 48,
                        height: 48,
                        borderRadius: BorderRadius.circular(2),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.namaLengkap,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600, fontSize: 12)),
                            Text("${jumlah}x • ${formatRupiah(p.harga)}",
                                style: TextStyle(fontSize: 11, color: context.teksRedup)),
                          ],
                        ),
                      ),
                      Text(formatRupiah(p.harga * jumlah),
                          style:
                          const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 14),

              // ---------------- KURIR (SPINNER) ----------------
              _judul("Kurir Pengiriman"),
              DropdownButtonFormField<String>(
                value: _kurir,
                isExpanded: true,
                decoration: dekor("Pilih Kurir", Icons.local_shipping_outlined),
                items: ShippingService.tarif.keys.map((k) {
                  final bool ok =
                      _info == null || ShippingService.tersedia(k, _info!.jarakKm);
                  final String label = _info == null
                      ? "$k (hitung jarak dulu)"
                      : "$k • ${formatRupiah(ShippingService.hitungOngkir(k, _info!.jarakKm))}"
                      " • ${ShippingService.estimasiTiba(k, _info!.durasiMenit)}"
                      "${ok ? '' : ' (di luar jangkauan)'}";
                  return DropdownMenuItem<String>(
                    value: k,
                    enabled: ok,
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: ok ? null : Colors.grey),
                    ),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val == null) return;
                  setState(() {
                    _kurir = val;
                    if (val == 'Same Day') _tanggalKirim = _hariIni;
                  });
                },
              ),
              const SizedBox(height: 18),

              // ---------------- TANGGAL (PICKER) ----------------
              _judul("Tanggal Pengiriman"),
              InkWell(
                onTap: _pilihTanggal,
                child: InputDecorator(
                  decoration: dekor("Tanggal Kirim", Icons.calendar_month_outlined),
                  child: Text(
                    _tanggalKirim == null
                        ? "Ketuk untuk memilih tanggal"
                        : _formatTanggal(_tanggalKirim!),
                    style: TextStyle(
                      fontSize: 12,
                      color: _tanggalKirim == null ? context.teksRedup : null,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // ---------------- METODE BAYAR (RADIO) ----------------
              _judul("Metode Pembayaran"),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: context.garis),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: Column(
                  children: _metodeList.map((m) {
                    return RadioListTile<String>(
                      value: m,
                      groupValue: _metode,
                      dense: true,
                      title: Text(
                        m,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: _metode == m ? FontWeight.w700 : FontWeight.normal,
                        ),
                      ),
                      onChanged: (val) {
                        if (val != null) setState(() => _metode = val);
                      },
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 22),

              // ---------------- RINCIAN BIAYA ----------------
              Container(
                padding: const EdgeInsets.all(16),
                color: context.abu,
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Subtotal Produk", style: TextStyle(fontSize: 12)),
                        Text(formatRupiah(subtotal),
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Ongkos Kirim ($_kurir)",
                            style: const TextStyle(fontSize: 12)),
                        Text(_info == null ? "-" : formatRupiah(ongkir),
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w600)),
                      ],
                    ),
                    Divider(height: 18, color: context.garis),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Total Pembayaran",
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                        Text(formatRupiah(subtotal + ongkir),
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 16)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // ---------------- BAYAR ----------------
              ElevatedButton(
                onPressed: _isLoading ? null : _bayar,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                ),
                child: _isLoading
                    ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: context.teksTombol),
                )
                    : const Text("BAYAR SEKARANG"),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}