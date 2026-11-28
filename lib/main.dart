// ============================================================================
// FILE: lib/main.dart
//
// Menggunakan yang tidak tertera di materi kuliah:
// 1. Code: `WidgetsFlutterBinding.ensureInitialized()` dan `Supabase.initialize(...)`
//    - Manfaatnya: Memastikan engine Flutter siap menjalankan proses asynchronous
//      (baca penyimpanan lokal & koneksi backend) sebelum widget UI pertama dirender.
//    - Digunakan di code ini untuk: Inisialisasi Supabase serta memuat Night Mode,
//      sesi login, dan cache keranjang sebelum `runApp()` dipanggil.
//
// 2. Code: `ValueNotifier<ThemeMode>` dan `ValueListenableBuilder`
//    - Manfaatnya: State global ringan tanpa package state-management eksternal,
//      sehingga perubahan tema dari halaman Profil langsung mengubah seluruh aplikasi.
//    - Digunakan di code ini untuk: Mengganti Light Mode dan Night Mode saat Switch digeser.
//
// 3. Code: Penentuan halaman awal berdasarkan sesi login (role admin / pelanggan)
//    - Manfaatnya: Pengguna yang sudah login langsung masuk ke halaman sesuai perannya.
//    - Digunakan di code ini untuk: `home: halamanAwal` pada MaterialApp.
// ============================================================================

import 'package:flutter/material.dart';
// (tambahan) package supabase_flutter: database cloud
import 'package:supabase_flutter/supabase_flutter.dart';
import 'admin/admin_dashboard_page.dart';
import 'halaman/login_page.dart';
import 'halaman/main_navigation.dart';
import 'produk/produk_model.dart';
import 'services/local_storage_service.dart';
import 'tema/mykonos_tema.dart';

// Pengontrol tema global (diubah dari halaman Profil)
final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.light);

// ID perangkat aktif untuk fitur Live Like (1 perangkat = 1 like)
String currentDeviceId = '';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://lhrnhqkextbfxxldxzdk.supabase.co',
    anonKey: 'sb_publishable_rlf5GAbL2LM_QY3wdaRhNA_RPt5UMGE',
  );

  final storage = LocalStorageService();
  final isDark = await storage.getDarkMode();
  themeNotifier.value = isDark ? ThemeMode.dark : ThemeMode.light;
  currentDeviceId = await storage.getIdentitas();
  keranjangBelanja = await storage.loadCart();
  refreshCartCount();

  // Tentukan halaman awal dari sesi login
  final session = await storage.getUserSession();
  Widget halamanAwal = const LoginPage();
  if (session != null) {
    halamanAwal = session['role'] == 'admin'
        ? const AdminDashboardPage()
        : const MainNavigation();
  }

  runApp(MyApp(halamanAwal: halamanAwal));
}

class MyApp extends StatelessWidget {
  final Widget halamanAwal;
  const MyApp({super.key, required this.halamanAwal});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, currentMode, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Mykonos Official Store',
          themeMode: currentMode,
          theme: MK.terang(),
          darkTheme: MK.gelap(),
          // Frame HP (maksimal 480px di layar lebar)
          builder: (context, child) {
            return Container(
              color: const Color(0xFF1A1A1A),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: ClipRRect(child: child),
                ),
              ),
            );
          },
          home: halamanAwal,
        );
      },
    );
  }
}