// ============================================================================
// FILE: lib/halaman/profil_page.dart
// RUJUKAN MATERI KULIAH: Pertemuan 10 - Data Persistence (SharedPreferences)
//
// Menggunakan yang tidak tertera di materi kuliah:
// 1. Code: `themeNotifier.value = ...` (ValueNotifier<ThemeMode> dari main.dart)
//    - Manfaatnya: Mengubah tema seluruh aplikasi secara langsung tanpa restart.
//    - Digunakan di code ini untuk: Switch Night Mode.
// 2. Code: `ApiService().updateUserProfile()` + `LocalStorageService.saveUserProfile()`
//    - Manfaatnya: Profil disimpan ke database (tabel users) sehingga tidak hilang
//      saat login ulang, dan ke SharedPreferences untuk autofill Checkout.
//    - Digunakan di code ini untuk: Form Edit Data Diri & Alamat.
// 3. Code: `StatefulBuilder` di dalam `showModalBottomSheet`
//    - Manfaatnya: Memperbarui tampilan bottom sheet (status loading tombol) tanpa
//      membangun ulang seluruh halaman.
//    - Digunakan di code ini untuk: Tombol "Simpan" yang berubah saat proses simpan.
// ============================================================================

import 'package:flutter/material.dart';
import '../main.dart'; // themeNotifier
import '../services/api_service.dart';
import '../services/local_storage_service.dart';
import '../tema/mykonos_tema.dart';
import 'login_page.dart';
import 'riwayat_page.dart';
import '../services/intent_service.dart';

class ProfilPage extends StatefulWidget {
  const ProfilPage({super.key});

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  final LocalStorageService _storage = LocalStorageService();
  final ApiService _api = ApiService();

  Map<String, dynamic> _profil = {'nama': '', 'telepon': '', 'alamat': ''};
  String _email = '';
  String? _userId;
  late bool _isDarkMode;

  @override
  void initState() {
    super.initState();
    _isDarkMode = themeNotifier.value == ThemeMode.dark;
    _muatProfil();
  }

  Future<void> _muatProfil() async {
    final data = await _storage.getUserProfile();
    final sesi = await _storage.getUserSession();
    if (!mounted) return;
    setState(() {
      _profil = data;
      _email = sesi?['email']?.toString() ?? '';
      _userId = sesi?['user_id']?.toString();
    });
  }

  void _bukaFormEditProfil() {
    final formKey = GlobalKey<FormState>();
    final namaC = TextEditingController(text: _profil['nama']?.toString() ?? '');
    final hpC = TextEditingController(text: _profil['telepon']?.toString() ?? '');
    final alamatC = TextEditingController(text: _profil['alamat']?.toString() ?? '');
    bool menyimpan = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                  20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("EDIT DATA DIRI & ALAMAT",
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.5)),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: namaC,
                        decoration: const InputDecoration(labelText: "Nama Lengkap"),
                        validator: (v) =>
                        (v == null || v.trim().isEmpty) ? "Nama wajib diisi" : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: hpC,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(labelText: "Nomor Telepon"),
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
                        controller: alamatC,
                        maxLines: 3,
                        decoration: const InputDecoration(labelText: "Alamat Lengkap"),
                        validator: (v) => (v == null || v.trim().length < 10)
                            ? "Alamat minimal 10 karakter"
                            : null,
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: menyimpan
                              ? null
                              : () async {
                            if (!formKey.currentState!.validate()) return;
                            final nama = namaC.text.trim();
                            final hp = hpC.text.trim();
                            final alamat = alamatC.text.trim();

                            setModal(() => menyimpan = true);
                            try {
                              // 1. Simpan ke database (tabel users)
                              if (_userId != null && _userId!.isNotEmpty) {
                                await _api.updateUserProfile(
                                  userId: _userId!,
                                  nama: nama,
                                  noTelepon: hp,
                                  alamat: alamat,
                                );
                              }
                              // 2. Simpan ke perangkat (autofill Checkout)
                              await _storage.saveUserProfile(
                                nama: nama,
                                telepon: hp,
                                alamat: alamat,
                              );
                              await _muatProfil();
                              if (ctx.mounted) Navigator.pop(ctx);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                        "Data diri & alamat tersimpan di database ✅"),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (ctx.mounted) {
                                setModal(() => menyimpan = false);
                              }
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(e
                                        .toString()
                                        .replaceFirst('Exception: ', '')),
                                    backgroundColor: MK.sale,
                                  ),
                                );
                              }
                            }
                          },
                          style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14)),
                          child: menyimpan
                              ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: ctx.teksTombol),
                          )
                              : const Text("SIMPAN PERUBAHAN"),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      namaC.dispose();
      hpC.dispose();
      alamatC.dispose();
    });
  }
  // Intent implisit: membuka WhatsApp / telepon / email lewat aplikasi lain
  void _bukaCustomerCare() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(),
      builder: (ctx) {
        Future<void> jalankan(Future<bool> Function() aksi) async {
          Navigator.pop(ctx);
          final bool berhasil = await aksi();
          if (!berhasil && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Tidak ada aplikasi yang dapat membuka tautan ini.'),
                backgroundColor: MK.sale,
              ),
            );
          }
        }

        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 18, 20, 6),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('HUBUNGI CUSTOMER CARE',
                      style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.chat_rounded),
                title: const Text('WhatsApp'),
                subtitle: const Text('Chat langsung dengan toko'),
                onTap: () => jalankan(() => IntentService.bukaWhatsApp(
                    pesan: 'Halo Mykonos, saya ${_profil['nama']} ingin bertanya.')),
              ),
              ListTile(
                leading: const Icon(Icons.call_rounded),
                title: const Text('Telepon'),
                subtitle: Text(IntentService.nomorTelepon),
                onTap: () => jalankan(() => IntentService.teleponToko()),
              ),
              ListTile(
                leading: const Icon(Icons.email_rounded),
                title: const Text('Email'),
                subtitle: Text(IntentService.emailToko),
                onTap: () => jalankan(() => IntentService.kirimEmail(
                    subjek: 'Pertanyaan pelanggan Mykonos',
                    isi: 'Halo Mykonos,\n\n')),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _logout() async {
    final bool? yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar Akun?'),
        content: const Text('Kamu harus masuk lagi untuk berbelanja.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true), child: const Text('KELUAR')),
        ],
      ),
    );
    if (yakin != true) return;

    await _storage.logout();
    currentDeviceId = await _storage.getIdentitas();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
          (route) => false,
    );
  }

  Widget _menu(IconData ikon, String judul, String sub, VoidCallback onTap) => ListTile(
    leading: Icon(ikon),
    title: Text(judul, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
    subtitle: Text(sub, style: const TextStyle(fontSize: 11)),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AKUN')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Kartu profil
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                border: Border.all(color: context.garis),
                borderRadius: BorderRadius.circular(2),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 38,
                    backgroundColor: context.tombol,
                    child: Icon(Icons.person, size: 42, color: context.teksTombol),
                  ),
                  const SizedBox(height: 10),
                  Text(_profil['nama']?.toString() ?? '',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  if (_email.isNotEmpty)
                    Text(_email,
                        style: TextStyle(fontSize: 11, color: context.teksRedup)),
                  const SizedBox(height: 2),
                  Text(_profil['telepon']?.toString() ?? '',
                      style: TextStyle(fontSize: 12, color: context.teksRedup)),
                  const SizedBox(height: 6),
                  Text(_profil['alamat']?.toString() ?? '',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11, color: context.teksRedup)),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _bukaFormEditProfil,
                    icon: const Icon(Icons.edit_location_alt_rounded, size: 16),
                    label: const Text("EDIT DATA DIRI & ALAMAT",
                        style: TextStyle(fontSize: 11)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Menu (Riwayat & Night Mode)
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: context.garis),
                borderRadius: BorderRadius.circular(2),
              ),
              child: Column(
                children: [
                  _menu(
                    Icons.receipt_long_rounded,
                    "Riwayat Pesanan Saya",
                    "Cek status, lacak pengiriman & konfirmasi pesanan selesai",
                        () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const RiwayatPage()),
                    ),
                  ),
                  Divider(height: 1, color: context.garis),
                  SwitchListTile(
                    secondary: Icon(
                        _isDarkMode ? Icons.dark_mode_rounded : Icons.light_mode_rounded),
                    title: const Text("Night Mode (Tema Gelap)",
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      _isDarkMode ? "Tema gelap aktif & tersimpan" : "Tema terang aktif",
                      style: const TextStyle(fontSize: 11),
                    ),
                    value: _isDarkMode,
                    onChanged: (val) async {
                      setState(() => _isDarkMode = val);
                      // Ini yang membuat SELURUH aplikasi berganti tema
                      themeNotifier.value = val ? ThemeMode.dark : ThemeMode.light;
                      await _storage.setDarkMode(val);
                    },
                  ),
                  Divider(height: 1, color: context.garis),
                  _menu(
                    Icons.support_agent_rounded,
                    "Customer Care",
                    "Hubungi toko lewat WhatsApp, telepon, atau email",
                    _bukaCustomerCare,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Info kelompok
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border.all(color: context.tombol, width: 1.5),
                borderRadius: BorderRadius.circular(2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.groups_rounded, size: 22),
                      SizedBox(width: 8),
                      Text("INFORMASI KELOMPOK 3 UAS",
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 1)),
                    ],
                  ),
                  Divider(height: 22, color: context.garis),
                  _infoRow("Mata Kuliah", "Mobile Programming (SI34006)"),
                  _infoRow("Dosen Pengampu", "Novario Jaya Perdana, S.Kom., M.T."),
                  _infoRow("Program Studi", "Sistem Informasi - Untar"),
                  const SizedBox(height: 12),
                  const Text("Anggota Kelompok 3:",
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  const SizedBox(height: 6),
                  _anggota("1. Raden Krisna Satrio", "NIM: 825240075 (Ketua)"),
                  _anggota("2. Lateef Ahmad Syaukany", "NIM: 825240145"),
                  _anggota("3. Hillary Natalia", "NIM: 825240086"),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Keluar
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _logout,
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text("KELUAR AKUN"),
                style: OutlinedButton.styleFrom(
                  foregroundColor: MK.sale,
                  side: const BorderSide(color: MK.sale),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: context.teksRedup, fontSize: 12)),
        Flexible(
          child: Text(value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
        ),
      ],
    ),
  );

  Widget _anggota(String nama, String nim) => Container(
    margin: const EdgeInsets.only(bottom: 4),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    color: context.abu,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(nama, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        Text(nim, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
      ],
    ),
  );
}