// ============================================================================
// FILE: lib/widgets/gambar_produk.dart
//
// Menggunakan yang tidak tertera di materi kuliah:
// 1. Code: `CachedNetworkImage` (package cached_network_image)
//    - Manfaatnya: Menyimpan gambar jaringan di cache perangkat sehingga tidak diunduh ulang.
//    - Digunakan di code ini untuk: Gambar produk yang berasal dari URL (http/https).
// 2. Code: `Image.asset` dengan `errorBu ilder`
//    - Manfaatnya: Menampilkan gambar lokal dari folder assets/images/ dan gambar cadangan
//      bila file tidak ditemukan.
//    - Digunakan di code ini untuk: Gambar produk yang disimpan di aset aplikasi.
// ============================================================================
// (tambahan) package cached_network_image: gambar jaringan dengan cache
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class GambarProduk extends StatelessWidget {
  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  const GambarProduk({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final cleanUrl = url.trim();
    Widget imageWidget;

    if (cleanUrl.isEmpty) {
      imageWidget = _fallbackWidget();
    } else if (cleanUrl.startsWith('http')) {
      imageWidget = CachedNetworkImage(
        imageUrl: cleanUrl,
        width: width,
        height: height,
        fit: fit,
        memCacheWidth: 500,
        placeholder: (context, url) => Container(
          width: width,
          height: height,
          color: Colors.grey.withValues(alpha: 0.1),
          child: const Center(
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ),
        errorWidget: (context, url, error) {
          debugPrint('ERROR GAMBAR SUPABASE [$url]: $error');
          return _fallbackWidget();
        },
      );
    } else {
      imageWidget = Image.asset(
        cleanUrl,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) {
          debugPrint('ERROR GAMBAR ASET [$cleanUrl]: $error');
          return _fallbackWidget();
        },
      );
    }

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: imageWidget,
      );
    }
    return imageWidget;
  }

  Widget _fallbackWidget() {
    return Container(
      width: width,
      height: height,
      color: Colors.grey.withValues(alpha: 0.15),
      child: const Icon(Icons.broken_image_outlined, color: Colors.grey),
    );
  }
}