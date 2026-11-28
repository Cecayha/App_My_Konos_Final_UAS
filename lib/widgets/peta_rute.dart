// ============================================================================
// FILE: lib/widgets/peta_rute.dart
//
// Menggunakan yang tidak tertera di materi kuliah:
// 1. Code: `FlutterMap`, `TileLayer`, `PolylineLayer`, `MarkerLayer` (package flutter_map)
//    - Manfaatnya: Menampilkan peta OpenStreetMap interaktif lengkap dengan garis rute
//      dan penanda lokasi tanpa API key.
//    - Digunakan di code ini untuk: Pratinjau rute di Checkout dan peta Lacak Pengiriman
//      (penanda gudang, tujuan, dan kurir).
// ============================================================================

import 'package:flutter/material.dart';
// (tambahan) package flutter_map: peta OpenStreetMap
import 'package:flutter_map/flutter_map.dart';
// (tambahan) package latlong2: tipe koordinat
import 'package:latlong2/latlong.dart';
import '../tema/mykonos_tema.dart';

class PetaRute extends StatelessWidget {
  final List<LatLng> rute;
  final LatLng asal;
  final LatLng tujuan;
  final LatLng? posisiKurir;
  final double tinggi;
  final bool interaktif;

  const PetaRute({
    super.key,
    required this.rute,
    required this.asal,
    required this.tujuan,
    this.posisiKurir,
    this.tinggi = 200,
    this.interaktif = false,
  });

  @override
  Widget build(BuildContext context) {
    final List<LatLng> titik = rute.length > 1 ? rute : [asal, tujuan];

    return SizedBox(
      height: tinggi,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: FlutterMap(
          key: ValueKey('${tujuan.latitude}_${tujuan.longitude}_${titik.length}'),
          options: MapOptions(
            initialCameraFit: CameraFit.bounds(
              bounds: LatLngBounds.fromPoints(titik),
              padding: const EdgeInsets.all(40),
            ),
            interactionOptions: InteractionOptions(
              flags: interaktif ? InteractiveFlag.all : InteractiveFlag.none,
            ),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.uasappmykonos',
            ),
            PolylineLayer(
              polylines: [
                Polyline(points: titik, strokeWidth: 4, color: context.tombol),
              ],
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: asal,
                  width: 34,
                  height: 34,
                  child: Container(
                    decoration: const BoxDecoration(color: MK.hitam, shape: BoxShape.circle),
                    child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 18),
                  ),
                ),
                Marker(
                  point: tujuan,
                  width: 40,
                  height: 40,
                  alignment: Alignment.topCenter,
                  child: const Icon(Icons.location_on, color: MK.sale, size: 38),
                ),
                if (posisiKurir != null)
                  Marker(
                    point: posisiKurir!,
                    width: 38,
                    height: 38,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: MK.hitam, width: 2),
                      ),
                      child: const Icon(Icons.two_wheeler_rounded, color: MK.hitam, size: 20),
                    ),
                  ),
              ],
            ),
            const SimpleAttributionWidget(
              source: Text('© OpenStreetMap contributors', style: TextStyle(fontSize: 9)),
            ),
          ],
        ),
      ),
    );
  }
}