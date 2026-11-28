// ============================================================================
// FILE: lib/halaman/register_page.dart
// RUJUKAN MATERI KULIAH: Pertemuan 10 - Data Persistence (SharedPreferences)
//                        & Pertemuan 11 - Networking & API Integration
//
// Menggunakan yang tidak tertera di materi kuliah:
// 1. Code: `Form` + `TextFormField(validator)` dan `GlobalKey<FormState>`
//    - Manfaatnya: Validasi banyak input sekaligus sebelum data dikirim.
//    - Digunakan di code ini untuk: Validasi nama, email, password, telepon, dan alamat.
// 2. Code: `ApiService().registerUser()` (insert ke tabel `users` di Supabase)
//    - Manfaatnya: Menyimpan akun baru ke database cloud dan menolak email yang sudah terdaftar.
//    - Digunakan di code ini untuk: Pendaftaran akun pelanggan.
// 3. Code: `LocalStorageService().saveUserSession()`
//    - Manfaatnya: Pengguna langsung masuk tanpa login ulang setelah mendaftar.
//    - Digunakan di code ini untuk: Menyimpan sesi dan data profil awal.
// ============================================================================
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/local_storage_service.dart';
import '../tema/mykonos_tema.dart';
import 'main_navigation.dart';
import '../main.dart'; // currentDeviceId

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final ApiService _api = ApiService();
  final LocalStorageService _storage = LocalStorageService();
  final _formKey = GlobalKey<FormState>();

  final _namaC = TextEditingController();
  final _emailC = TextEditingController();
  final _passC = TextEditingController();
  final _hpC = TextEditingController();
  final _alamatC = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _namaC.dispose();
    _emailC.dispose();
    _passC.dispose();
    _hpC.dispose();
    _alamatC.dispose();
    super.dispose();
  }

  Future<void> _prosesRegister() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final user = await _api.registerUser(
        nama: _namaC.text,
        email: _emailC.text,
        password: _passC.text,
        noTelepon: _hpC.text,
        alamat: _alamatC.text,
      );

      await _storage.saveUserSession(
        userId: user['id'].toString(),
        nama: user['nama'] ?? '',
        email: user['email'] ?? '',
        noTelepon: user['no_telepon'] ?? '',
        alamat: user['alamat'] ?? '',
        role: 'pelanggan',
      );

      currentDeviceId = await _storage.getIdentitas();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pendaftaran berhasil! Selamat datang.')),
      );

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const MainNavigation()),
            (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: MK.sale,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('DAFTAR AKUN')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Data profil dan alamat ini otomatis digunakan saat Checkout.',
                style: TextStyle(fontSize: 12, color: context.teksRedup),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _namaC,
                decoration: const InputDecoration(
                  labelText: 'Nama Lengkap',
                  prefixIcon: Icon(Icons.person_outline, size: 18),
                ),
                validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailC,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.email_outlined, size: 18),
                ),
                validator: (v) => (v == null || !v.contains('@'))
                    ? 'Masukkan email valid'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _passC,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password (min. 6 karakter)',
                  prefixIcon: Icon(Icons.lock_outline, size: 18),
                ),
                validator: (v) => (v == null || v.length < 6)
                    ? 'Password minimal 6 karakter'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _hpC,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'No. Telepon / WhatsApp',
                  prefixIcon: Icon(Icons.phone_outlined, size: 18),
                ),
                validator: (v) => (v == null || v.trim().length < 8)
                    ? 'Nomor telepon wajib diisi'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _alamatC,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Alamat Lengkap Pengiriman',
                  prefixIcon: Icon(Icons.location_on_outlined, size: 18),
                ),
                validator: (v) => (v == null || v.trim().length < 10)
                    ? 'Masukkan alamat lengkap'
                    : null,
              ),
              const SizedBox(height: 22),
              ElevatedButton(
                onPressed: _isLoading ? null : _prosesRegister,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                child: _isLoading
                    ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : const Text(
                  'DAFTAR & MASUK',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}