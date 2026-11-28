// ============================================================================
// FILE: lib/services/intent_service.dart
// RUJUKAN MATERI KULIAH: Pertemuan ... (isi sesuai slide Intents/Navigasi)
//
// Menggunakan yang tidak tertera di materi kuliah:
// 1. Code: package `url_launcher` -> `launchUrl(uri, mode: LaunchMode.externalApplication)`
//    - Manfaatnya: Mengirim Implicit Intent Android ke aplikasi lain (WhatsApp, Dialer,
//      Email) tanpa menulis kode native.
//    - Digunakan di code ini untuk: Tombol Customer Care pada halaman Akun.
// 2. Code: `Uri` dengan skema `https` (ACTION_VIEW), `tel` (ACTION_DIAL), `mailto` (ACTION_SENDTO)
//    - Manfaatnya: Skema URI menentukan aplikasi mana yang dipilih Android untuk menangani intent.
//    - Digunakan di code ini untuk: Membuka chat WhatsApp, panggilan telepon, dan email toko.
// ============================================================================

// (tambahan) package url_launcher: mengirim Implicit Intent ke aplikasi lain
import 'package:url_launcher/url_launcher.dart';

class IntentService {
  // Ganti dengan kontak customer care yang sebenarnya
  static const String nomorWhatsApp = '6281200000001'; // format internasional tanpa tanda +
  static const String nomorTelepon = '+6281200000001';
  static const String emailToko = 'admin@mykonos.com';

  // Mengirim intent; mengembalikan false bila tidak ada aplikasi yang bisa menanganinya
  static Future<bool> _buka(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  // ACTION_VIEW -> WhatsApp
  static Future<bool> bukaWhatsApp({String pesan = ''}) => _buka(
    Uri.parse('https://wa.me/$nomorWhatsApp?text=${Uri.encodeComponent(pesan)}'),
  );

  // ACTION_DIAL -> aplikasi telepon
  static Future<bool> teleponToko() => _buka(Uri(scheme: 'tel', path: nomorTelepon));

  // ACTION_SENDTO -> aplikasi email
  static Future<bool> kirimEmail({String subjek = '', String isi = ''}) => _buka(
    Uri.parse(
      'mailto:$emailToko?subject=${Uri.encodeComponent(subjek)}'
          '&body=${Uri.encodeComponent(isi)}',
    ),
  );
}