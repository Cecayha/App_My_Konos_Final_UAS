// ============================================================================
// FILE: lib/services/local_storage_service.dart
// RUJUKAN MATERI KULIAH: Pertemuan 10 - Data Persistence (Slide 10-12: SharedPreferencesAsync)
//                        & Pertemuan 11 - Networking & API Integration (Slide 10 & 13: dart:convert)
//
// Menggunakan yang tidak tertera di materi kuliah:
// 1. Code: `jsonEncode()` / `jsonDecode()` dari `dart:convert`
//    - Manfaatnya: Mengubah isi keranjang (List/objek Dart) menjadi String JSON agar bisa
//      disimpan, karena SharedPreferences hanya mendukung tipe data primitif.
//    - Digunakan di code ini untuk: `saveCart()` dan `loadCart()`.
// 2. Code: `import 'dart:math';` dan `Random.secure()`
//    - Manfaatnya: Membuat angka acak aman tanpa package tambahan.
//    - Digunakan di code ini untuk: Membuat `device_id` unik saat aplikasi pertama dipasang.
// 3. Code: `saveUserSession()`, `getUserSession()`, `clearUserSession()`, `logout()`
//    - Manfaatnya: Menyimpan sesi login (id, nama, email, role) secara permanen sehingga
//      pengguna tidak perlu login ulang saat aplikasi dibuka kembali.
//    - Digunakan di code ini untuk: Menentukan halaman awal (login/admin/beranda).
// 4. Code: `getIdentitas()`
//    - Manfaatnya: Memisahkan data like, wishlist, dan pesanan per akun (`user_<id>`),
//      bukan per perangkat.
//    - Digunakan di code ini untuk: Menentukan pemilik like, wishlist, dan riwayat pesanan.
// ============================================================================
import 'dart:convert';
import 'dart:math';
// (tambahan) package shared_preferences: penyimpanan lokal permanen (SharedPreferencesAsync)
import 'package:shared_preferences/shared_preferences.dart';
import '../produk/produk_model.dart';

class LocalStorageService {
  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();

  static const String _keyDarkMode = 'dark_mode';
  static const String _keyDeviceId = 'device_id';
  static const String _keyUserId = 'user_id';
  static const String _keyUserName = 'user_name';
  static const String _keyUserEmail = 'user_email';
  static const String _keyUserPhone = 'user_phone';
  static const String _keyUserAddress = 'user_address';
  static const String _keyUserRole = 'user_role';
  static const String _keyCartCache = 'cart_cache';

  // 1. NIGHT MODE
  Future<void> setDarkMode(bool isDark) async {
    await _prefs.setBool(_keyDarkMode, isDark);
  }

  Future<bool> getDarkMode() async {
    final bool? saved = await _prefs.getBool(_keyDarkMode);
    return saved ?? false;
  }

  // 2. DEVICE ID
  Future<String> getOrCreateDeviceId() async {
    final String? existingId = await _prefs.getString(_keyDeviceId);

    if (existingId != null && existingId.isNotEmpty) {
      return existingId;
    }

    final random = Random.secure();

    final newId =
        'dev_${DateTime.now().millisecondsSinceEpoch}_${random.nextInt(999999)}';

    await _prefs.setString(_keyDeviceId, newId);

    return newId;
  }
  // Identitas pemilik like / wishlist / pesanan.
  // Sudah login -> 'user_<id akun>' (data terpisah per akun)
  // Belum login -> id perangkat
  Future<String> getIdentitas() async {
    final userId = await _prefs.getString(_keyUserId);
    if (userId != null && userId.isNotEmpty) return 'user_$userId';
    return getOrCreateDeviceId();
  }

  // Keluar akun: hapus sesi + keranjang supaya akun berikutnya mulai bersih
  Future<void> logout() async {
    await clearUserSession();
    await _prefs.remove(_keyCartCache);
    keranjangBelanja = [];
    daftarProdukParfum = [];
    refreshCartCount();
  }

  // 3. SESI LOGIN & ROLE ROUTING
  Future<void> saveUserSession({
    required String userId,
    required String nama,
    required String email,
    required String noTelepon,
    required String alamat,
    required String role,
  }) async {
    await _prefs.setString(_keyUserId, userId);
    await _prefs.setString(_keyUserName, nama);
    await _prefs.setString(_keyUserEmail, email);
    await _prefs.setString(_keyUserPhone, noTelepon);
    await _prefs.setString(_keyUserAddress, alamat);
    await _prefs.setString(_keyUserRole, role);
  }

  Future<Map<String, dynamic>?> getUserSession() async {
    final userId = await _prefs.getString(_keyUserId);
    final role = await _prefs.getString(_keyUserRole);

    if (userId == null ||
        userId.isEmpty ||
        role == null ||
        role.isEmpty) {
      return null;
    }

    return {
      'user_id': userId,
      'nama': await _prefs.getString(_keyUserName) ?? '',
      'email': await _prefs.getString(_keyUserEmail) ?? '',
      'no_telepon': await _prefs.getString(_keyUserPhone) ?? '',
      'alamat': await _prefs.getString(_keyUserAddress) ?? '',
      'role': role,
    };
  }

  Future<void> clearUserSession() async {
    await _prefs.remove(_keyUserId);
    await _prefs.remove(_keyUserName);
    await _prefs.remove(_keyUserEmail);
    await _prefs.remove(_keyUserPhone);
    await _prefs.remove(_keyUserAddress);
    await _prefs.remove(_keyUserRole);
  }

  // 4. PROFIL PENERIMA
  Future<void> saveUserProfile({
    required String nama,
    required String telepon,
    required String alamat,
  }) async {
    await _prefs.setString(_keyUserName, nama);
    await _prefs.setString(_keyUserPhone, telepon);
    await _prefs.setString(_keyUserAddress, alamat);
  }

  Future<Map<String, dynamic>> getUserProfile() async {
    final nama = await _prefs.getString(_keyUserName) ?? '';
    final telepon = await _prefs.getString(_keyUserPhone) ?? '';
    final alamat = await _prefs.getString(_keyUserAddress) ?? '';

    return {
      'nama': nama,
      'telepon': telepon,
      'alamat': alamat,
    };
  }

  // 5. CACHE KERANJANG
  Future<void> saveCart(
      List<Map<String, dynamic>> cartList,
      ) async {

    final encodedList = cartList.map((item) {
      final ProdukParfum produk = item['produk'] as ProdukParfum;

      return {
        'produk': produk.toJson(),
        'jumlah': item['jumlah'],
        'dipilih': item['dipilih'],
      };
    }).toList();

    await _prefs.setString(
      _keyCartCache,
      jsonEncode(encodedList),
    );
    refreshCartCount();
  }

  Future<List<Map<String, dynamic>>> loadCart() async {
    final String? rawJson = await _prefs.getString(_keyCartCache);

    if (rawJson == null || rawJson.isEmpty) {
      return [];
    }

    try {
      final List<dynamic> decoded = jsonDecode(rawJson);

      return decoded.map<Map<String, dynamic>>((item) {
        return {
          'produk': ProdukParfum.fromJson(
            Map<String, dynamic>.from(item['produk']),
          ),
          'jumlah': item['jumlah'] ?? 1,
          'dipilih': item['dipilih'] ?? true,
        };
      }).toList();
    } catch (e) {
      return [];
    }
  }
}
