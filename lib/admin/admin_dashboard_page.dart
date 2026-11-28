// ============================================================================
// FILE: lib/admin/admin_dashboard_page.dart
// RUJUKAN MATERI KULIAH: Pertemuan 11 - Networking & API Integration (FutureBuilder + Service)
//
// Menggunakan yang tidak tertera di materi kuliah:
// 1. Code: `Future.wait([...])`
//    - Manfaatnya: Menjalankan beberapa permintaan database secara paralel sehingga lebih cepat.
//    - Digunakan di code ini untuk: Memuat produk, pesanan, dan pelanggan sekaligus.
// 2. Code: Widget tab terpisah (`TabRingkasan`, `TabProduk`, `TabPesanan`, `TabPelanggan`)
//    dengan parameter callback (`Future<void> Function()`, `void Function(...)`)
//    - Manfaatnya: Kode panel admin yang panjang dipecah per tab sehingga mudah dibaca dan
//      dirawat; halaman ini hanya memegang data dan memanggil API.
//    - Digunakan di code ini untuk: Menampilkan 4 panel (Ringkasan, Produk, Pesanan, Pelanggan).
// 3. Code: `BottomNavigationBar` 4 tab dan `LocalStorageService().logout()`
//    - Manfaatnya: Berpindah panel tanpa berpindah halaman dan keluar akun dengan data bersih.
//    - Digunakan di code ini untuk: Navigasi panel admin dan tombol Logout.
// ============================================================================

import 'package:flutter/material.dart';
import '../halaman/login_page.dart';
import '../main.dart'; // currentDeviceId
import '../produk/pesanan_model.dart';
import '../produk/produk_model.dart';
import '../services/api_service.dart';
import '../services/local_storage_service.dart';
import '../tema/mykonos_tema.dart';
import 'admin_form_produk.dart';
import 'tab_pelanggan.dart';
import 'tab_pesanan.dart';
import 'tab_produk.dart';
import 'tab_ringkasan.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  final ApiService _api = ApiService();
  final LocalStorageService _storage = LocalStorageService();

  int _tabIndex = 0;
  bool _isLoading = true;

  List<ProdukParfum> _produkList = [];
  List<Pesanan> _pesananList = [];
  List<Map<String, dynamic>> _pelangganList = [];

  @override
  void initState() {
    super.initState();
    _muatSemuaData();
  }

  // Memuat semua data admin sekaligus (paralel)
  Future<void> _muatSemuaData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _api.fetchAllProductsAdmin(),
        _api.fetchAllOrdersAdmin(),
        _api.fetchCustomersWithStats(),
      ]);
      if (!mounted) return;
      setState(() {
        _produkList = results[0] as List<ProdukParfum>;
        _pesananList = results[1] as List<Pesanan>;
        _pelangganList = results[2] as List<Map<String, dynamic>>;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat data admin: $e'),
          backgroundColor: MK.sale,
        ),
      );
    }
  }

  Future<void> _logout() async {
    await _storage.logout();
    currentDeviceId = await _storage.getIdentitas();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
          (route) => false,
    );
  }

  // ----- Aksi yang dipanggil oleh tab-tab -----
  Future<void> _ubahStatusPesanan(String orderId, String statusBaru) async {
    await _api.updateOrderStatus(orderId, statusBaru);
    await _muatSemuaData();
  }

  void _tambahProduk() =>
      bukaFormProduk(context, api: _api, onSelesai: _muatSemuaData);

  void _editProduk(ProdukParfum p) =>
      bukaFormProduk(context, api: _api, produk: p, onSelesai: _muatSemuaData);

  Future<void> _hapusProduk(ProdukParfum p) =>
      konfirmasiHapusProduk(context, api: _api, produk: p, onSelesai: _muatSemuaData);

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      TabRingkasan(
        produkList: _produkList,
        pesananList: _pesananList,
        onRefresh: _muatSemuaData,
        onRestock: _editProduk,
      ),
      TabProduk(
        produkList: _produkList,
        onRefresh: _muatSemuaData,
        onTambah: _tambahProduk,
        onEdit: _editProduk,
        onHapus: _hapusProduk,
      ),
      TabPesanan(
        pesananList: _pesananList,
        onRefresh: _muatSemuaData,
        onUbahStatus: _ubahStatusPesanan,
      ),
      TabPelanggan(
        produkList: _produkList,
        pelangganList: _pelangganList,
        onRefresh: _muatSemuaData,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('MYKONOS ADMIN PANEL'),
        actions: [
          IconButton(
            tooltip: 'Refresh Data',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _muatSemuaData,
          ),
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_rounded),
            onPressed: _logout,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : pages[_tabIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tabIndex,
        onTap: (i) => setState(() => _tabIndex = i),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard),
            label: 'Ringkasan',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory_2_outlined),
            activeIcon: Icon(Icons.inventory_2),
            label: 'Produk',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.local_shipping_outlined),
            activeIcon: Icon(Icons.local_shipping),
            label: 'Pesanan',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.analytics_outlined),
            activeIcon: Icon(Icons.analytics),
            label: 'Pelanggan',
          ),
        ],
      ),
    );
  }
}