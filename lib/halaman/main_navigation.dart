// ============================================================================
// FILE: lib/halaman/main_navigation.dart
//
// Menggunakan yang tidak tertera di materi kuliah:
// 1. Code: `IndexedStack`
//    - Manfaatnya: Semua tab tetap hidup di memori sehingga Beranda tidak ke-reset
//      (scroll, filter, hasil pencarian) saat pindah tab.
//    - Digunakan di code ini untuk: Menampung Beranda, Wishlist, Keranjang, dan Akun.
// 2. Code: `ValueListenableBuilder<int>` pada `cartCountNotifier`
//    - Manfaatnya: Badge jumlah keranjang berubah otomatis begitu isi keranjang berubah.
//    - Digunakan di code ini untuk: Badge angka pada ikon Keranjang.
// ============================================================================

import 'package:flutter/material.dart';
import '../produk/produk_model.dart';
import '../tema/mykonos_tema.dart';
import 'beranda_page.dart';
import 'wishlist_page.dart';
import 'keranjang_page.dart';
import 'profil_page.dart';

class MainNavigation extends StatefulWidget {
  final int initialIndex;
  const MainNavigation({super.key, this.initialIndex = 0});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  void _pindahTab(int index) => setState(() => _currentIndex = index);

  @override
  Widget build(BuildContext context) {
    // Wishlist & Keranjang SENGAJA tidak const agar ter-refresh tiap pindah tab
    final List<Widget> pages = [
      BerandaPage(onPindahKeKeranjang: () => _pindahTab(2)),
      WishlistPage(),
      KeranjangPage(),
      const ProfilPage(),
    ];

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: context.kartu,
          border: Border(top: BorderSide(color: context.garis)),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: _pindahTab,
          type: BottomNavigationBarType.fixed,
          backgroundColor: context.kartu,
          selectedItemColor: context.tombol,
          unselectedItemColor: context.teksRedup,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
          unselectedLabelStyle: const TextStyle(fontSize: 11),
          elevation: 0,
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Beranda',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.bookmark_outline_rounded),
              activeIcon: Icon(Icons.bookmark_rounded),
              label: 'Saved',
            ),
            BottomNavigationBarItem(
              icon: ValueListenableBuilder<int>(
                valueListenable: cartCountNotifier,
                builder: (context, total, _) => Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(Icons.shopping_bag_outlined),
                    if (total > 0)
                      Positioned(
                        right: -8,
                        top: -5,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: context.tombol,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '$total',
                            style: TextStyle(
                              color: context.teksTombol,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              activeIcon: const Icon(Icons.shopping_bag_rounded),
              label: 'Keranjang',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              activeIcon: Icon(Icons.person_rounded),
              label: 'Akun',
            ),
          ],
        ),
      ),
    );
  }
}