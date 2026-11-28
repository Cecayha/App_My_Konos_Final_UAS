// ============================================================================
// FILE: lib/halaman/tracking_page.dart
// RUJUKAN MATERI KULIAH: Pertemuan 11 - Networking & API Integration
//
// Menggunakan yang tidak tertera di materi kuliah:
// 1. Code: `ShippingService().hitungRute()` (REST API Nominatim + OSRM)
//    - Manfaatnya: Mengambil rute jalan, jarak, dan waktu tempuh nyata ke alamat tujuan.
//    - Digunakan di code ini untuk: Garis rute, sisa jarak, dan estimasi tiba.
// 2. Code: `Timer.periodic` (dart:async)
//    - Manfaatnya: Menjalankan perhitungan berulang tiap interval waktu tertentu.
//    - Digunakan di code ini untuk: Menggerakkan penanda kurir sepanjang rute
//      (simulasi dipercepat, karena GPS kurir asli tidak tersedia lewat API publik).
// ============================================================================

import 'dart:async';
import 'package:flutter/material.dart';
// (tambahan) package latlong2: koordinat & perhitungan jarak
import 'package:latlong2/latlong.dart';
import '../produk/pesanan_model.dart';
import '../services/shipping_service.dart';
import '../tema/mykonos_tema.dart';
import '../widgets/peta_rute.dart';

class TrackingPage extends StatefulWidget {
  final Pesanan pesanan;
  const TrackingPage({super.key, required this.pesanan});

  @override
  State<TrackingPage> createState() => _TrackingPageState();
}

class _TrackingPageState extends State<TrackingPage> {
  final ShippingService _shipping = ShippingService();

  // Durasi simulasi satu perjalanan penuh (detik)
  static const int _simDetik = 60;

  InfoPengiriman? _info;
  String? _error;
  bool _loading = true;

  Timer? _timer;
  double _progress = 0; // 0.0 - 1.0
  List<double> _cum = []; // jarak kumulatif (meter) tiap titik rute
  double _total = 0;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _muat() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final info = await _shipping.hitungRute(widget.pesanan.alamatPengiriman);
      if (!mounted) return;
      _siapkanRute(info);
      setState(() {
        _info = info;
        _loading = false;
      });
      _mulaiSimulasi();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _siapkanRute(InfoPengiriman info) {
    const jarak = Distance();
    _cum = [0];
    for (int i = 1; i < info.rute.length; i++) {
      _cum.add(_cum.last + jarak.distance(info.rute[i - 1], info.rute[i]));
    }
    _total = _cum.last;
  }

  void _mulaiSimulasi() {
    _timer?.cancel();
    setState(() => _progress = 0);
    _timer = Timer.periodic(const Duration(milliseconds: 500), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        _progress += 0.5 / _simDetik;
        if (_progress >= 1) {
          _progress = 1;
          t.cancel();
        }
      });
    });
  }

  // Posisi kurir sepanjang garis rute berdasarkan progress
  LatLng _posisi() {
    final rute = _info!.rute;
    if (rute.length < 2 || _total == 0) return rute.first;
    final target = _total * _progress;
    for (int i = 1; i < _cum.length; i++) {
      if (_cum[i] >= target) {
        final seg = _cum[i] - _cum[i - 1];
        final t = seg == 0 ? 0.0 : (target - _cum[i - 1]) / seg;
        final a = rute[i - 1];
        final b = rute[i];
        return LatLng(
          a.latitude + (b.latitude - a.latitude) * t,
          a.longitude + (b.longitude - a.longitude) * t,
        );
      }
    }
    return rute.last;
  }

  String get _status {
    if (_progress <= 0) return 'Kurir menjemput paket dari gudang';
    if (_progress < 1) return 'Paket dalam perjalanan ke alamat tujuan';
    return 'Paket telah tiba di alamat tujuan';
  }

  Widget _langkah(String teks, bool selesai) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Icon(
          selesai ? Icons.check_circle : Icons.radio_button_unchecked,
          size: 18,
          color: selesai ? context.tombol : context.teksRedup,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            teks,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selesai ? FontWeight.w700 : FontWeight.normal,
              color: selesai ? null : context.teksRedup,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _stat(String label, String nilai) => Expanded(
    child: Column(
      children: [
        Text(label, style: TextStyle(fontSize: 10, color: context.teksRedup)),
        const SizedBox(height: 2),
        Text(nilai,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final p = widget.pesanan;

    return Scaffold(
      appBar: AppBar(title: const Text('LACAK PENGIRIMAN')),
      body: _loading
          ? const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text("Mengambil rute dari API...", style: TextStyle(fontSize: 12)),
          ],
        ),
      )
          : _error != null
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.wrong_location_outlined,
                  size: 56, color: context.teksRedup),
              const SizedBox(height: 10),
              Text(_error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: context.teksRedup)),
              const SizedBox(height: 14),
              ElevatedButton(onPressed: _muat, child: const Text("COBA LAGI")),
            ],
          ),
        ),
      )
          : Column(
        children: [
          PetaRute(
            rute: _info!.rute,
            asal: _info!.asal,
            tujuan: _info!.tujuan,
            posisiKurir: _posisi(),
            tinggi: MediaQuery.of(context).size.height * 0.42,
            interaktif: true,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Row(
              children: [
                const Icon(Icons.storefront_rounded, size: 16),
                const SizedBox(width: 4),
                const Text('Gudang Mykonos', style: TextStyle(fontSize: 11)),
                const SizedBox(width: 8),
                Icon(Icons.arrow_forward_rounded, size: 14, color: context.teksRedup),
                const SizedBox(width: 8),
                const Icon(Icons.location_on, size: 16, color: MK.sale),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Alamatmu: ${p.alamatPengiriman}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_status,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(
                    "Simulasi posisi kurir (dipercepat). Rute, jarak, dan waktu "
                        "tempuh berasal dari API OSRM.",
                    style: TextStyle(fontSize: 10, color: context.teksRedup),
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: _progress,
                    minHeight: 4,
                    backgroundColor: context.garis,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _stat("Sisa jarak",
                          "${(_info!.jarakKm * (1 - _progress)).toStringAsFixed(1)} km"),
                      _stat(
                        "Estimasi tiba",
                        ShippingService.formatDurasi(
                            (_info!.durasiMenit * (1 - _progress)).ceil()),
                      ),
                      _stat("Jarak total",
                          "${_info!.jarakKm.toStringAsFixed(1)} km"),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Divider(color: context.garis),
                  _langkah("Pesanan dibuat", true),
                  _langkah("Pesanan dikemas & siap dikirim", true),
                  _langkah("Kurir ${p.kurir} dalam perjalanan", _progress > 0),
                  _langkah("Paket tiba di tujuan", _progress >= 1),
                  Divider(color: context.garis),
                  const SizedBox(height: 4),
                  Text("Penerima: ${p.namaPenerima}",
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600)),
                  Text(p.alamatPengiriman,
                      style: TextStyle(fontSize: 11, color: context.teksRedup)),
                  Text("No. Pesanan: ${p.id}",
                      style: TextStyle(fontSize: 11, color: context.teksRedup)),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _mulaiSimulasi,
                      icon: const Icon(Icons.replay_rounded, size: 18),
                      label: const Text("ULANGI SIMULASI"),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}