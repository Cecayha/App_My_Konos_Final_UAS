// ============================================================================
// FILE: lib/halaman/login_page.dart
// RUJUKAN MATERI KULIAH: Pertemuan 10 - Data Persistence (SharedPreferences)
//                        & Pertemuan 11 - Networking & API Integration
//
// Menggunakan yang tidak tertera di materi kuliah:
// 1. Code: `ApiService().loginUser()` (query tabel `users` di Supabase)
//    - Manfaatnya: Memeriksa email & password langsung di database cloud.
//    - Digunakan di code ini untuk: Proses masuk akun pelanggan dan admin.
// 2. Code: `Navigator.pushAndRemoveUntil` dan pengarahan berdasarkan `role`
//    - Manfaatnya: Menghapus riwayat halaman sehingga tombol Back tidak kembali ke login,
//      serta membedakan tampilan admin dan pelanggan.
//    - Digunakan di code ini untuk: Menuju AdminDashboardPage atau MainNavigation.
// 3. Code: `LocalStorageService().saveUserSession()` dan `getIdentitas()`
//    - Manfaatnya: Menyimpan sesi login permanen dan memisahkan like/wishlist/pesanan per akun.
//    - Digunakan di code ini untuk: Mengingat pengguna yang sudah login.
// ============================================================================
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/local_storage_service.dart';
import '../tema/mykonos_tema.dart';
import '../admin/admin_dashboard_page.dart';
import 'main_navigation.dart';
import 'register_page.dart';
import 'package:uasappmykonos/main.dart'; // currentDeviceId

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final ApiService _api = ApiService();
  final LocalStorageService _storage = LocalStorageService();
  final _formKey = GlobalKey<FormState>();

  final _emailC = TextEditingController();
  final _passC = TextEditingController();
  bool _obscure = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailC.dispose();
    _passC.dispose();
    super.dispose();
  }

  Future<void> _prosesLogin() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final user = await _api.loginUser(
        email: _emailC.text,
        password: _passC.text,
      );

      final String role = (user['role'] ?? 'pelanggan').toString();

      await _storage.saveUserSession(
        userId: user['id'].toString(),
        nama: user['nama'] ?? '',
        email: user['email'] ?? '',
        noTelepon: user['no_telepon'] ?? '',
        alamat: user['alamat'] ?? '',
        role: role,
      );

      currentDeviceId = await _storage.getIdentitas();

      if (!mounted) return;
      final Widget tujuan = role == 'admin'
          ? const AdminDashboardPage()
          : const MainNavigation();

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => tujuan),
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
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(
                        'assets/images/mykonos_logo.jpg',
                        width: 64,
                        height: 64,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'MYKONOS',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 6,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'OFFICIAL FRAGRANCE STORE',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 2.5,
                      color: context.teksRedup,
                    ),
                  ),
                  const SizedBox(height: 36),
                  const Text(
                    'SIGN IN',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Masuk untuk mengakses katalog atau panel operasional toko.',
                    style: TextStyle(fontSize: 12, color: context.teksRedup),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _emailC,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.email_outlined, size: 18),
                    ),
                    validator: (v) => (v == null || !v.contains('@'))
                        ? 'Masukkan email yang valid'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _passC,
                    obscureText: _obscure,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline_rounded, size: 18),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscure ? Icons.visibility_off : Icons.visibility,
                          size: 18,
                        ),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                    validator: (v) => (v == null || v.isEmpty)
                        ? 'Password wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 22),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _prosesLogin,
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
                      'MASUK',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Belum punya akun? ',
                        style: TextStyle(fontSize: 12, color: context.teksRedup),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RegisterPage(),
                          ),
                        ),
                        child: const Text(
                          'Daftar Sekarang',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  // Shortcut Demo UAS (Memudahkan pengujian saat presentasi)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: context.kartu,
                      border: Border.all(color: context.garis),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'AKSES CEPAT DEMO UAS',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                            color: context.teksRedup,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  _emailC.text = 'admin@mykonos.com';
                                  _passC.text = 'admin123';
                                },
                                child: const Text(
                                  'Isi Admin',
                                  style: TextStyle(fontSize: 11),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  _emailC.text = 'krisna@mykonos.com';
                                  _passC.text = '123456';
                                },
                                child: const Text(
                                  'Isi Pelanggan',
                                  style: TextStyle(fontSize: 11),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}