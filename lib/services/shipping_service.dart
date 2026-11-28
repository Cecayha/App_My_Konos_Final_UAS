// ============================================================================
// FILE: lib/services/shipping_service.dart
// RUJUKAN MATERI KULIAH: Pertemuan 11 - Networking & API Integration
//                        (Slide 10 & 13: package http + dart:convert, Slide 14: Class Model,
//                         Slide 15-16: Service & Error Handling)
//
// Menggunakan yang tidak tertera di materi kuliah:
// 1. Code: Nominatim API (OpenStreetMap) -> https://nominatim.openstreetmap.org/search
//    - Manfaatnya: Geocoding, mengubah alamat tulisan menjadi koordinat (lat, lon).
//    - Digunakan di code ini untuk: Menentukan titik tujuan dari alamat penerima.
// 2. Code: OSRM API -> https://router.project-osrm.org/route/v1/driving/...
//    - Manfaatnya: Routing, menghitung jarak (meter), durasi (detik), dan garis rute jalan.
//    - Digunakan di code ini untuk: Jarak pengiriman, estimasi waktu, ongkir otomatis,
//      dan garis rute pada peta.
// 3. Code: package `latlong2` (`LatLng`, `Distance`)
//    - Manfaatnya: Tipe koordinat & perhitungan jarak antar dua titik di bumi.
//    - Digunakan di code ini untuk: Titik gudang/tujuan serta cadangan hitung jarak garis
//      lurus bila server rute tidak dapat dihubungi.
// ============================================================================

import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
// (tambahan) package http: memanggil REST API eksternal (Pertemuan 11)
import 'package:http/http.dart' as http;
// (tambahan) package latlong2: koordinat & perhitungan jarak
import 'package:latlong2/latlong.dart';

// Model hasil perhitungan pengiriman
class InfoPengiriman {
  final LatLng asal;
  final LatLng tujuan;
  final double jarakKm;
  final int durasiMenit;
  final List<LatLng> rute;
  final bool estimasi; // true = hanya perkiraan garis lurus (server rute tidak merespons)

  InfoPengiriman({
    required this.asal,
    required this.tujuan,
    required this.jarakKm,
    required this.durasiMenit,
    required this.rute,
    this.estimasi = false,
  });
}

class TarifKurir {
  final int dasar; // biaya dasar (Rp)
  final int perKm; // biaya per kilometer (Rp)
  final double maxKm; // batas jangkauan
  const TarifKurir(this.dasar, this.perKm, this.maxKm);
}

class ShippingService {
  // Alamat my konos -> alamat pembeli jelas.
  static const LatLng lokasiToko = LatLng(-6.1859, 106.9087);

  // Tarif contoh (boleh disesuaikan)
  static const Map<String, TarifKurir> tarif = {
    'Reguler': TarifKurir(9000, 1000, 100000),
    'Express': TarifKurir(14000, 1800, 100000),
    'Same Day': TarifKurir(20000, 2500, 40),
  };

  static bool tersedia(String kurir, double km) => km <= (tarif[kurir]?.maxKm ?? 0);

  // Ongkir = dasar + (tarif per km x jarak), dibulatkan ke atas per Rp 500
  static int hitungOngkir(String kurir, double km) {
    final t = tarif[kurir] ?? tarif['Reguler']!;
    final double mentah = t.dasar + (t.perKm * km);
    return ((mentah / 500).ceil()) * 500;
  }

  static String formatDurasi(int menit) {
    if (menit < 60) return '$menit menit';
    return '${menit ~/ 60} jam ${menit % 60} mnt';
  }

  static String estimasiTiba(String kurir, int durasiMenit) {
    switch (kurir) {
      case 'Same Day':
        return '± ${formatDurasi(durasiMenit + 60)}';
      case 'Express':
        return '1 hari';
      default:
        return '2-3 hari';
    }
  }

  Map<String, String> get _headers => {
    'Accept': 'application/json',
    // Nominatim mewajibkan identitas aplikasi (browser tidak mengizinkan header ini)
    if (!kIsWeb) 'User-Agent': 'UASMykonosApp/1.0 (tugas kuliah Mobile Programming)',
  };

  // 1. GEOCODING: alamat -> koordinat (Nominatim)
  Future<LatLng?> cariKoordinat(String alamat) async {
    for (final q in _variasiQuery(alamat)) {
      try {
        final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
          'q': q,
          'format': 'jsonv2',
          'limit': '1',
          'countrycodes': 'id',
        });
        final res =
        await http.get(uri, headers: _headers).timeout(const Duration(seconds: 10));
        if (res.statusCode == 200) {
          final List<dynamic> data = jsonDecode(res.body);
          if (data.isNotEmpty) {
            return LatLng(
              double.parse(data[0]['lat'].toString()),
              double.parse(data[0]['lon'].toString()),
            );
          }
        }
      } catch (_) {
        // coba variasi berikutnya
      }
      // Kebijakan Nominatim: maksimal 1 request per detik
      await Future.delayed(const Duration(milliseconds: 1100));
    }
    return null;
  }

  // Alamat panjang sering tidak ditemukan, jadi dicoba beberapa versi yang lebih sederhana
  List<String> _variasiQuery(String alamat) {
    final hasil = <String>[];
    void tambah(String s) {
      final b = s.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (b.isNotEmpty && !hasil.contains(b)) hasil.add(b);
    }

    final bagian =
    alamat.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    tambah(alamat);
    tambah(alamat.replaceAll(RegExp(r'\b(no|nomor)\.?\s*\d+\w*', caseSensitive: false), ''));
    if (bagian.length > 2) tambah(bagian.sublist(bagian.length - 3).join(', '));
    if (bagian.length > 1) tambah(bagian.sublist(bagian.length - 2).join(', '));
    if (bagian.isNotEmpty) tambah(bagian.last);
    return hasil.take(4).toList();
  }

  // 2. ROUTING: toko -> tujuan (OSRM). Jika gagal, pakai perkiraan garis lurus.
  Future<InfoPengiriman> hitungRute(String alamat) async {
    final tujuan = await cariKoordinat(alamat);
    if (tujuan == null) {
      throw Exception(
        'Alamat tidak ditemukan di peta. Tulis nama jalan, kelurahan, dan kota dengan lebih lengkap.',
      );
    }

    try {
      final uri = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/'
            '${lokasiToko.longitude},${lokasiToko.latitude};'
            '${tujuan.longitude},${tujuan.latitude}'
            '?overview=full&geometries=geojson',
      );
      final res = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) {
        final Map<String, dynamic> json = jsonDecode(res.body);
        if (json['code'] == 'Ok') {
          final r = json['routes'][0];
          final rute = (r['geometry']['coordinates'] as List)
              .map<LatLng>((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
              .toList();
          return InfoPengiriman(
            asal: lokasiToko,
            tujuan: tujuan,
            jarakKm: (r['distance'] as num).toDouble() / 1000,
            durasiMenit: ((r['duration'] as num).toDouble() / 60).ceil(),
            rute: rute,
          );
        }
      }
    } catch (_) {
      // lanjut ke cadangan
    }

    final double km = const Distance().distance(lokasiToko, tujuan) / 1000 * 1.3;
    return InfoPengiriman(
      asal: lokasiToko,
      tujuan: tujuan,
      jarakKm: km,
      durasiMenit: (km / 25 * 60).ceil(),
      rute: [lokasiToko, tujuan],
      estimasi: true,
    );
  }
}