// ============================================================================
// FILE: lib/services/api_service.dart
// RUJUKAN MATERI KULIAH: Pertemuan 11 - Networking & API Integration
//                        (Slide 15-16: Service & Error Handling)
//
// Menggunakan yang tidak tertera di materi kuliah:
// 1. Code: `Supabase.instance.client` (package supabase_flutter)
//    - Manfaatnya: SDK database cloud PostgreSQL; query select/insert/update/delete
//      tanpa menyusun URL endpoint manual.
//    - Digunakan di code ini untuk: Katalog, like, wishlist, order, akun, dan panel admin.
//      (REST API eksternal peta & rute ada di shipping_service.dart.)
// 2. Code: `.stream(primaryKey: ['id'])`
//    - Manfaatnya: Koneksi realtime yang mendorong perubahan baris database ke aplikasi.
//    - Digunakan di code ini untuk: Live Like antar perangkat.
// 3. Code: `PostgrestException`
//    - Manfaatnya: Menangkap pesan error asli dari database agar mudah ditelusuri.
//    - Digunakan di code ini untuk: Pesan gagal simpan pesanan, profil, dan like.
// ============================================================================

// (tambahan) package supabase_flutter: SDK database cloud
import 'package:supabase_flutter/supabase_flutter.dart';
import '../produk/pesanan_model.dart';
import '../produk/produk_model.dart';

class ApiService {
  final SupabaseClient _supabase = Supabase.instance.client;

  static int _toInt(dynamic v, [int def = 0]) {
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? def;
  }

  // id produk bertipe TEXT, jadi diurutkan sebagai angka (1,2,3,...,10)
  static void _urutkanById(List<ProdukParfum> list) =>
      list.sort((a, b) => _toInt(a.id).compareTo(_toInt(b.id)));

  // ==========================================================================
  // 1. KATALOG PRODUK + STATUS LIKE & WISHLIST PERANGKAT INI
  // ==========================================================================

  Future<List<ProdukParfum>> fetchProducts(String deviceId) async {
    final List<dynamic> productResponse =
    await _supabase.from('products').select();

    final List<dynamic> likesResponse = await _supabase
        .from('likes')
        .select('product_id')
        .eq('device_id', deviceId);
    final likedIds =
    likesResponse.map<String>((r) => r['product_id'].toString()).toSet();

    final List<dynamic> wishlistResponse = await _supabase
        .from('wishlists')
        .select('product_id')
        .eq('device_id', deviceId);
    final wishlistedIds =
    wishlistResponse.map<String>((r) => r['product_id'].toString()).toSet();

    final list = productResponse.map((json) {
      final map = Map<String, dynamic>.from(json);
      final id = map['id'].toString();
      return ProdukParfum.fromJson(
        map,
        isLikedByDevice: likedIds.contains(id),
        isWishlistedByDevice: wishlistedIds.contains(id),
      );
    }).toList();

    _urutkanById(list);
    daftarProdukParfum = list;
    return list;
  }

  // ==========================================================================
  // 2. LIVE LIKE REALTIME
  // ==========================================================================

  Stream<Map<String, int>> streamLiveLikes() {
    return _supabase.from('products').stream(primaryKey: ['id']).map((rows) {
      final result = <String, int>{};
      for (final row in rows) {
        result[row['id'].toString()] = _toInt(row['likes']);
      }
      return result;
    });
  }

  // Angka likes di tabel products dihitung OTOMATIS oleh trigger SQL
  // (trigger_update_likes), jadi aplikasi cukup insert/delete baris di `likes`.
  // true = sekarang di-like, false = like dibatalkan.
  Future<bool> toggleLike({
    required String productId,
    required String deviceId,
  }) async {
    try {
      final existing = await _supabase
          .from('likes')
          .select('id')
          .eq('product_id', productId)
          .eq('device_id', deviceId)
          .maybeSingle();

      if (existing != null) {
        await _supabase
            .from('likes')
            .delete()
            .eq('product_id', productId)
            .eq('device_id', deviceId);
        return false;
      }

      await _supabase.from('likes').insert({
        'product_id': productId,
        'device_id': deviceId,
      });
      return true;
    } on PostgrestException catch (e) {
      throw Exception('Gagal memperbarui like: ${e.message}');
    }
  }

  // ==========================================================================
  // 3. WISHLIST PER PERANGKAT
  // ==========================================================================

  Future<void> syncWishlist({
    required String productId,
    required String deviceId,
    required bool isFavorite,
  }) async {
    try {
      if (isFavorite) {
        await _supabase.from('wishlists').upsert({
          'product_id': productId,
          'device_id': deviceId,
        }, onConflict: 'product_id,device_id');
      } else {
        await _supabase
            .from('wishlists')
            .delete()
            .eq('product_id', productId)
            .eq('device_id', deviceId);
      }
    } on PostgrestException catch (e) {
      throw Exception('Gagal menyinkronkan wishlist: ${e.message}');
    }
  }

  // ==========================================================================
  // 4. CHECKOUT & RIWAYAT PESANAN PELANGGAN
  // ==========================================================================

  // Stok berkurang OTOMATIS lewat trigger SQL (trigger_kurangi_stok) saat
  // order_items dibuat, jadi tidak boleh dikurangi lagi di sini.
  Future<void> createOrder(Pesanan pesanan, {String? userId}) async {
    try {
      // 1. Pastikan stok masih cukup sebelum membuat pesanan
      for (final item in pesanan.items) {
        final row = await _supabase
            .from('products')
            .select('stok')
            .eq('id', item.productId)
            .maybeSingle();
        if (row == null) {
          throw Exception('Produk ${item.namaProduk} sudah tidak tersedia.');
        }
        final int stok = _toInt(row['stok']);
        if (stok < item.jumlah) {
          throw Exception('Stok ${item.namaProduk} tinggal $stok botol.');
        }
      }

      // 2. Simpan data utama pesanan (id WAJIB dikirim: orders.id bertipe TEXT)
      await _supabase.from('orders').insert({
        'id': pesanan.id,
        'device_id': pesanan.deviceId,
        'nama_penerima': pesanan.namaPenerima,
        'no_telepon': pesanan.noTelepon,
        'alamat_pengiriman': pesanan.alamatPengiriman,
        'kurir': pesanan.kurir,
        'ongkir': pesanan.ongkir,
        'tanggal_kirim': pesanan.tanggalKirim,
        'metode_pembayaran': pesanan.metodePembayaran,
        'total_harga': pesanan.totalHarga,
        'status': pesanan.status,
        if (userId != null && userId.isNotEmpty) 'user_id': userId,
      });

      // 3. Simpan rincian item; bila gagal, pesanan dibatalkan (rollback)
      if (pesanan.items.isNotEmpty) {
        try {
          await _supabase
              .from('order_items')
              .insert(pesanan.items.map((i) => i.toJson(pesanan.id)).toList());
        } catch (e) {
          await _supabase.from('orders').delete().eq('id', pesanan.id);
          rethrow;
        }
      }
    } on PostgrestException catch (e) {
      throw Exception('Gagal menyimpan pesanan ke database: ${e.message}');
    }
  }

  Future<List<Pesanan>> fetchOrders(String deviceId) async {
    final List<dynamic> data = await _supabase
        .from('orders')
        .select('*, order_items(*)')
        .eq('device_id', deviceId)
        .order('created_at', ascending: false);

    return data
        .map((row) => Pesanan.fromJson(Map<String, dynamic>.from(row)))
        .toList();
  }

  Future<void> markOrderCompleted(String orderId) async {
    await _supabase
        .from('orders')
        .update({'status': 'Selesai'})
        .eq('id', orderId);
  }

  // ==========================================================================
  // 5. AKUN (TABEL users)
  // CATATAN: password disimpan polos hanya untuk keperluan tugas kuliah.
  // ==========================================================================

  Future<Map<String, dynamic>> registerUser({
    required String nama,
    required String email,
    required String password,
    required String noTelepon,
    required String alamat,
  }) async {
    final cleanEmail = email.trim().toLowerCase();

    final existing = await _supabase
        .from('users')
        .select('id')
        .eq('email', cleanEmail)
        .maybeSingle();

    if (existing != null) {
      throw Exception('Email sudah terdaftar. Silakan gunakan email lain.');
    }

    final response = await _supabase
        .from('users')
        .insert({
      'nama': nama.trim(),
      'email': cleanEmail,
      'password': password,
      'no_telepon': noTelepon.trim(),
      'alamat': alamat.trim(),
      'role': 'pelanggan',
    })
        .select()
        .single();

    return Map<String, dynamic>.from(response);
  }

  Future<Map<String, dynamic>> loginUser({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();

    final response = await _supabase
        .from('users')
        .select()
        .eq('email', cleanEmail)
        .eq('password', password)
        .maybeSingle();

    if (response == null) {
      throw Exception('Email atau password salah.');
    }
    return Map<String, dynamic>.from(response);
  }

  // Simpan perubahan profil ke tabel users (bukan hanya di perangkat)
  Future<void> updateUserProfile({
    required String userId,
    required String nama,
    required String noTelepon,
    required String alamat,
  }) async {
    try {
      final List<dynamic> hasil = await _supabase
          .from('users')
          .update({
        'nama': nama.trim(),
        'no_telepon': noTelepon.trim(),
        'alamat': alamat.trim(),
      })
          .eq('id', userId)
          .select();

      if (hasil.isEmpty) {
        throw Exception('Akun tidak ditemukan di database. Silakan login ulang.');
      }
    } on PostgrestException catch (e) {
      throw Exception('Gagal menyimpan profil ke database: ${e.message}');
    }
  }

  // ==========================================================================
  // 6. PANEL ADMIN
  // ==========================================================================

  Future<List<ProdukParfum>> fetchAllProductsAdmin() async {
    final List<dynamic> data = await _supabase.from('products').select();
    final list = data
        .map((row) => ProdukParfum.fromJson(Map<String, dynamic>.from(row)))
        .toList();
    _urutkanById(list);
    return list;
  }

  // products.id bertipe TEXT tanpa default, jadi id baru dibuat di sini (max + 1)
  Future<void> createProduct(Map<String, dynamic> productData) async {
    try {
      final List<dynamic> rows = await _supabase.from('products').select('id');
      int maxId = 0;
      for (final r in rows) {
        final v = _toInt(r['id']);
        if (v > maxId) maxId = v;
      }
      productData['id'] = (maxId + 1).toString();
      await _supabase.from('products').insert(productData);
    } on PostgrestException catch (e) {
      throw Exception('Gagal menambah produk: ${e.message}');
    }
  }

  Future<void> updateProduct(String id, Map<String, dynamic> updates) async {
    try {
      await _supabase.from('products').update(updates).eq('id', id);
    } on PostgrestException catch (e) {
      throw Exception('Gagal memperbarui produk: ${e.message}');
    }
  }

  Future<void> deleteProduct(String id) async {
    await _supabase.from('products').delete().eq('id', id);
  }

  Future<List<Pesanan>> fetchAllOrdersAdmin() async {
    final List<dynamic> data = await _supabase
        .from('orders')
        .select('*, order_items(*)')
        .order('created_at', ascending: false);

    return data
        .map((row) => Pesanan.fromJson(Map<String, dynamic>.from(row)))
        .toList();
  }

  Future<void> updateOrderStatus(String orderId, String statusBaru) async {
    await _supabase
        .from('orders')
        .update({'status': statusBaru})
        .eq('id', orderId);
  }

  // Statistik pelanggan: pesanan dicocokkan lewat user_id (pesanan lama tanpa
  // user_id dicocokkan lewat nama penerima).
  Future<List<Map<String, dynamic>>> fetchCustomersWithStats() async {
    final List<dynamic> users = await _supabase
        .from('users')
        .select()
        .eq('role', 'pelanggan')
        .order('created_at', ascending: false);

    final List<dynamic> orders =
    await _supabase.from('orders').select('user_id, nama_penerima, total_harga');

    return users.map<Map<String, dynamic>>((u) {
      final userMap = Map<String, dynamic>.from(u);
      final String id = userMap['id'].toString();
      final String nama =
      (userMap['nama'] ?? '').toString().trim().toLowerCase();

      final milikUser = orders.where((o) {
        final uid = o['user_id']?.toString();
        if (uid != null && uid.isNotEmpty) return uid == id;
        return (o['nama_penerima'] ?? '').toString().trim().toLowerCase() == nama;
      }).toList();

      int totalBelanja = 0;
      for (final o in milikUser) {
        totalBelanja += _toInt(o['total_harga']);
      }

      return {
        ...userMap,
        'jumlah_transaksi': milikUser.length,
        'total_belanja': totalBelanja,
      };
    }).toList();
  }
}