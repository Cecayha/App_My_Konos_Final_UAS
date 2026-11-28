// ============================================================================
// FILE: lib/halaman/beranda_page.dart
// RUJUKAN MATERI KULIAH: Pertemuan 11 - Networking & API Integration (FutureBuilder)
//
// Menggunakan yang tidak tertera di materi kuliah:
// 1. Kode yang digunakan: FutureBuilder<List<ProdukParfum>>, RefreshIndicator,
//    DropdownButton<String>, StreamSubscription, ApiService & LocalStorageService.
// 2. Manfaatnya: Mengambil katalog parfum dari Supabase secara asynchronous dengan
//    4 kondisi UI (Loading, Error, Empty, Success), pull-to-refresh, pengurutan, dan
//    Live Like realtime lewat stream, serta sinkron keranjang ke penyimpanan lokal.
// 3. Digunakan di file ini untuk: Katalog dinamis bergaya website Mykonos, Like Live
//    (tap hati / double-tap kartu), filter 10 kategori aroma, pengurutan harga/likes,
//    dan validasi stok.
// ============================================================================

import 'dart:async';

import 'package:flutter/material.dart';

import '../main.dart'; // currentDeviceId
import '../produk/produk_model.dart';
import '../services/api_service.dart';
import '../services/local_storage_service.dart';
import '../tema/mykonos_tema.dart';
import '../widgets/gambar_produk.dart';
import '../widgets/kartu_produk.dart';
import '../widgets/notifikasi_atas.dart';
import 'detail_produk_page.dart';

class BerandaPage extends StatefulWidget {
  final VoidCallback? onPindahKeKeranjang;
  const BerandaPage({super.key, this.onPindahKeKeranjang});

  @override
  State<BerandaPage> createState() => _BerandaPageState();
}

class _BerandaPageState extends State<BerandaPage> {
  final ApiService _apiService = ApiService();
  final LocalStorageService _storage = LocalStorageService();

  late Future<List<ProdukParfum>> _futureProduk;
  StreamSubscription<Map<String, int>>? _likeSub;

  String kategoriTerpilih = "Semua";
  String urutanTerpilih = "Default";
  String kataKunciCari = "";
  final TextEditingController _searchController = TextEditingController();
  bool _isSyncingLike = false;

  // 10 kategori aroma (+ "Semua"). Teks harus SAMA dengan kolom `kategori` di Supabase.
  final List<String> daftarKategori = [
    "Semua",
    "Luxury Oud",
    "Floral Sweet",
    "Woody Spicy",
    "Sensual Rose",
    "Warm Intense",
    "Fresh Citrus",
    "Gourmand Sweet",
    "Soft Musky",
    "Exotic Tropical",
    "Cute Floral",
  ];

  final List<String> daftarUrutan = [
    "Default",
    "Terpopuler (Likes)",
    "Harga Termurah",
    "Harga Termahal",
  ];

  // Lencana keunggulan (diambil dari website resmi Mykonos)
  static const List<Map<String, dynamic>> _lencana = [
    {
      'ikon': Icons.card_giftcard_rounded,
      'teks': 'Free Vial for Every Purchase',
    },
    {'ikon': Icons.sell_outlined, 'teks': 'Exclusive Price'},
    {'ikon': Icons.money_off_csred_rounded, 'teks': 'No Cash On Delivery'},
    {'ikon': Icons.assignment_return_outlined, 'teks': 'Return within 7 days'},
    {'ikon': Icons.pets_outlined, 'teks': 'No Animal Testing'},
    {'ikon': Icons.flag_outlined, 'teks': 'Local Perfumes Made in Indonesia'},
  ];

  @override
  void initState() {
    super.initState();
    _muatDataProduk();

    // Live Like realtime: angka likes ikut berubah saat perangkat lain menekan like
    _likeSub = _apiService.streamLiveLikes().listen((counts) {
      if (!mounted) return;
      setState(() {
        for (final p in daftarProdukParfum) {
          final v = counts[p.id];
          if (v != null) p.likes = v;
        }
      });
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _likeSub?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _muatDataProduk() {
    _futureProduk = _apiService.fetchProducts(currentDeviceId).then((list) {
      _sinkronKeranjang(list);
      return list;
    });
  }

  // Cache keranjang berisi data produk lama (stok/likes basi), jadi diganti data terbaru
  void _sinkronKeranjang(List<ProdukParfum> katalog) {
    final baru = <Map<String, dynamic>>[];
    for (final item in keranjangBelanja) {
      final lama = item['produk'] as ProdukParfum;
      final idx = katalog.indexWhere((p) => p.id == lama.id);
      if (idx == -1 || katalog[idx].stok <= 0) continue;
      final p = katalog[idx];
      final int jml = (item['jumlah'] as int) > p.stok
          ? p.stok
          : item['jumlah'] as int;
      baru.add({'produk': p, 'jumlah': jml, 'dipilih': item['dipilih']});
    }
    keranjangBelanja = baru;
    _storage.saveCart(keranjangBelanja);
  }

  Future<void> _refreshData() async {
    setState(() {
      _muatDataProduk();
    });
    try {
      await _futureProduk;
    } catch (_) {
      // error ditampilkan oleh FutureBuilder
    }
  }

  void _notif(String judul, String pesan, {bool isError = false}) =>
      tampilkanNotifikasiAtas(context, judul, pesan, isError: isError);

  Future<void> _toggleLikeProduk(ProdukParfum item) async {
    if (_isSyncingLike) return;
    _isSyncingLike = true;

    final bool sebelumnya = item.isLiked;
    final int likesLama = item.likes;

    setState(() {
      item.isLiked = !sebelumnya;
      item.likes = !sebelumnya
          ? item.likes + 1
          : (item.likes > 0 ? item.likes - 1 : 0);
    });

    try {
      await _apiService.toggleLike(
        productId: item.id,
        deviceId: currentDeviceId,
      );

      if (!mounted) return;

      _notif(
        item.isLiked ? "Menyukai ${item.nama}" : "Batal Menyukai",
        item.isLiked
            ? "Total suka diperbarui secara live (${item.likes} likes)"
            : "Tanda suka pada ${item.nama} dibatalkan",
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          item.isLiked = sebelumnya;
          item.likes = likesLama;
        });

        _notif(
          "Gagal Menyinkronkan Like",
          "Periksa koneksi internetmu lalu coba lagi.",
          isError: true,
        );
      }
    } finally {
      _isSyncingLike = false;
    }
  }

  Future<void> _tambahKeKeranjangDirect(ProdukParfum produk) async {
    if (produk.stok <= 0) {
      _notif(
        "Stok Habis",
        "Maaf, varian ${produk.nama} sedang kosong.",
        isError: true,
      );
      return;
    }

    final int index = keranjangBelanja.indexWhere(
      (item) => item['produk'].id == produk.id,
    );
    final int jumlahSaatIni = index != -1
        ? (keranjangBelanja[index]['jumlah'] as int)
        : 0;

    if (jumlahSaatIni >= produk.stok) {
      _notif(
        "Batas Stok Tercapai",
        "Maksimal pembelian ${produk.nama} adalah ${produk.stok} botol.",
        isError: true,
      );
      return;
    }

    setState(() {
      if (index != -1) {
        keranjangBelanja[index]['jumlah'] += 1;
      } else {
        keranjangBelanja.add({"produk": produk, "jumlah": 1, "dipilih": true});
      }
    });

    await _storage.saveCart(keranjangBelanja);
    if (!mounted) return;
    _notif(
      "Keranjang Berhasil Ditambahkan!",
      "${produk.nama} masuk ke keranjang belanja 🛒",
    );
  }

  // Long Press: Quick Preview Notes
  void _tampilkanQuickPreview(ProdukParfum produk) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GambarProduk(
                    url: produk.gambar,
                    width: 64,
                    height: 64,
                    borderRadius: BorderRadius.circular(2),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          produk.namaLengkap,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          formatHargaWeb(produk.harga),
                          style: TextStyle(fontSize: 13, color: ctx.teksRedup),
                        ),
                        Text(
                          "Stok: ${produk.stok} botol • ${produk.kategori}",
                          style: TextStyle(fontSize: 11, color: ctx.teksRedup),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                "Quick Notes Preview",
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                "• Top Notes: ${produk.topNotes}",
                style: const TextStyle(fontSize: 12),
              ),
              Text(
                "• Middle Notes: ${produk.middleNotes}",
                style: const TextStyle(fontSize: 12),
              ),
              Text(
                "• Base Notes: ${produk.baseNotes}",
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => DetailProdukPage(produk: produk),
                      ),
                    ).then((_) => setState(() {}));
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text("LIHAT DETAIL"),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _pillLike(ProdukParfum item) {
    return InkWell(
      onTap: () => _toggleLikeProduk(item),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: context.kartu.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              item.isLiked
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              color: MK.sale,
              size: 14,
            ),
            const SizedBox(width: 4),
            Text(
              "${item.likes}",
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chipKategori(String k) {
    final bool aktif = kategoriTerpilih == k;
    return GestureDetector(
      onTap: () => setState(() => kategoriTerpilih = k),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: aktif ? context.tombol : Colors.transparent,
          border: Border.all(color: aktif ? context.tombol : context.garis),
          borderRadius: BorderRadius.circular(2),
        ),
        child: Text(
          k,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: aktif ? context.teksTombol : null,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
        ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: Image.asset(
          'assets/images/mykonos_logo.jpg',
          width: 24,
          height: 24,
          fit: BoxFit.cover,
        ),
      ),
      const SizedBox(width: 8),
        const Text(
          'MYKONOS',
          style: TextStyle(
            fontSize: 20,
            letterSpacing: 6,
            fontWeight: FontWeight.w800,
          ),
        ),
          ],
        ),

        actions: [
          IconButton(
            tooltip: "Segarkan Katalog",
            onPressed: _refreshData,
            icon: const Icon(Icons.refresh_rounded, size: 22),
          ),
        ],
      ),
      body: Column(
        children: [
          // Bar pengumuman seperti di website
          Container(
            width: double.infinity,
            color: MK.hitam,
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: const Text(
              'FREE VIALS FOR EVERY PURCHASE',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.8,
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: context.tombol,
              onRefresh: _refreshData,
              child: FutureBuilder<List<ProdukParfum>>(
                future: _futureProduk,
                builder: (context, snapshot) {
                  // 1. LOADING
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 14),
                          Text(
                            "Memuat katalog parfum...",
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    );
                  }

                  // 2. ERROR
                  if (snapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.wifi_off_rounded,
                              size: 56,
                              color: context.teksRedup,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              "Gagal Memuat Katalog",
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              "Pastikan koneksi internet aktif.\n(${snapshot.error})",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11,
                                color: context.teksRedup,
                              ),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: () =>
                                  setState(() => _muatDataProduk()),
                              child: const Text("COBA LAGI"),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  // 3. EMPTY
                  final semuaData = snapshot.data ?? [];
                  if (semuaData.isEmpty) {
                    return const Center(
                      child: Text("Belum ada data parfum di server."),
                    );
                  }

                  // 4. SUCCESS: filter & urutkan
                  final List<ProdukParfum> produkTampil = semuaData.where((p) {
                    final bool cocokKategori =
                        (kategoriTerpilih == "Semua") ||
                        (p.kategori == kategoriTerpilih);
                    final bool cocokCari =
                        kataKunciCari.isEmpty ||
                        p.nama.toLowerCase().contains(
                          kataKunciCari.toLowerCase(),
                        );
                    return cocokKategori && cocokCari;
                  }).toList();

                  if (urutanTerpilih == "Terpopuler (Likes)") {
                    produkTampil.sort((a, b) => b.likes.compareTo(a.likes));
                  } else if (urutanTerpilih == "Harga Termurah") {
                    produkTampil.sort((a, b) => a.harga.compareTo(b.harga));
                  } else if (urutanTerpilih == "Harga Termahal") {
                    produkTampil.sort((a, b) => b.harga.compareTo(a.harga));
                  }

                  return SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Search
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                          child: TextField(
                            controller: _searchController,
                            onChanged: (val) =>
                                setState(() => kataKunciCari = val),
                            decoration: InputDecoration(
                              prefixIcon: const Icon(
                                Icons.search_rounded,
                                size: 20,
                              ),
                              hintText: "Cari parfum Mykonos...",
                              hintStyle: const TextStyle(fontSize: 12),
                              suffixIcon: kataKunciCari.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.clear, size: 18),
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() => kataKunciCari = "");
                                      },
                                    )
                                  : null,
                            ),
                          ),
                        ),

                        // Banner (teks diambil dari website Mykonos)
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          padding: const EdgeInsets.all(22),
                          color: MK.hitam,
                          child: const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'SALE! MOST POPULAR',
                                style: TextStyle(
                                  color: Color(0xFFBDBDBD),
                                  fontSize: 10,
                                  letterSpacing: 2,
                                ),
                              ),
                              SizedBox(height: 8),
                              Text(
                                'The Scent of a Slow Life',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  height: 1.2,
                                ),
                              ),
                              SizedBox(height: 6),
                              Text(
                                'Born in Indonesia and built for the world. '
                                'Skin-safe ingredients, long-lasting formulas.',
                                style: TextStyle(
                                  color: Color(0xFFD0D0D0),
                                  fontSize: 12,
                                  height: 1.4,
                                ),
                              ),
                              SizedBox(height: 12),
                              Text(
                                'Tap: Detail • Tap ♥ / 2x Tap: Like Live • Tahan: Preview',
                                style: TextStyle(
                                  color: Color(0xFF9E9E9E),
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Lencana
                        SizedBox(
                          height: 34,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            itemCount: _lencana.length,
                            itemBuilder: (context, i) => Container(
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(color: context.garis),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    _lencana[i]['ikon'] as IconData,
                                    size: 14,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    _lencana[i]['teks'] as String,
                                    style: const TextStyle(fontSize: 10),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),

                        // Explore Our Collection
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Explore Our Collection',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text.rich(
                                TextSpan(
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: context.teksRedup,
                                  ),
                                  children: const [
                                    TextSpan(
                                      text: 'Every fragrance tells a story, find your ',
                                    ),
                                    TextSpan(
                                      text: 'signature scent.',
                                      style: TextStyle(
                                        fontStyle: FontStyle.italic,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 36,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            itemCount: daftarKategori.length,
                            itemBuilder: (context, i) =>
                                _chipKategori(daftarKategori[i]),
                          ),
                        ),
                        const SizedBox(height: 22),

                        // Judul katalog + urutkan
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Shop All Products',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    "${produkTampil.length} produk",
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: context.teksRedup,
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                decoration: BoxDecoration(
                                  border: Border.all(color: context.garis),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                                child: DropdownButton<String>(
                                  value: urutanTerpilih,
                                  isDense: true,
                                  underline: const SizedBox(),
                                  dropdownColor: context.kartu,
                                  icon: const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 18,
                                  ),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface,
                                  ),
                                  items: daftarUrutan
                                      .map(
                                        (v) => DropdownMenuItem<String>(
                                          value: v,
                                          child: Text(v),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (val) {
                                    if (val != null)
                                      setState(() => urutanTerpilih = val);
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Grid produk
                        if (produkTampil.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(30),
                            child: Center(
                              child: Text(
                                "Produk yang kamu cari tidak ditemukan",
                              ),
                            ),
                          )
                        else
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  childAspectRatio: 0.52,
                                  crossAxisSpacing: 14,
                                  mainAxisSpacing: 18,
                                ),
                            itemCount: produkTampil.length,
                            itemBuilder: (context, index) {
                              final item = produkTampil[index];
                              return KartuProduk(
                                produk: item,
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          DetailProdukPage(produk: item),
                                    ),
                                  ).then((_) => setState(() {}));
                                },
                                onDoubleTap: () => _toggleLikeProduk(item),
                                onLongPress: () => _tampilkanQuickPreview(item),
                                onTambah: () => _tambahKeKeranjangDirect(item),
                                pojokKanan: _pillLike(item),
                              );
                            },
                          ),

                        // Footer (teks dari website)
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(top: 28),
                          padding: const EdgeInsets.all(22),
                          color: context.abu,
                          child: Column(
                            children: [
                              const Text(
                                'MYKONOS',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 5,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Born in Indonesia and built for the world, we create fragrances '
                                'with skin-safe ingredients, long-lasting formulas, and scents '
                                'designed to move with you through every moment.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11,
                                  height: 1.5,
                                  color: context.teksRedup,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                '© 2026 MYKONOS',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: context.teksRedup,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
