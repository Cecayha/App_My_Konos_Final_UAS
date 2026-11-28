// ============================================================================
// FILE: lib/tema/mykonos_tema.dart
//
// Menggunakan yang tidak tertera di materi kuliah:
// 1. Code: `ThemeData` kustom dan `extension WarnaMK on BuildContext`
//    - Manfaatnya: Semua warna & gaya (tombol, input, app bar) dipusatkan di satu file,
//      sehingga tampilan aplikasi bisa disamakan dengan website resmi Mykonos hanya dengan
//      mengubah konstanta warna di sini.
//    - Digunakan di code ini untuk: Tema Terang & Night Mode seluruh halaman.
// ============================================================================

import 'package:flutter/material.dart';

class MK {
  MK._();

  // ====== PALET: ubah di sini kalau ingin disamakan persis dengan website ======
  static const Color hitam = Color(0xFF121212);
  static const Color putih = Color(0xFFFFFFFF);
  static const Color abuMuda = Color(0xFFF5F5F5);
  static const Color garisTerang = Color(0xFFE3E3E3);
  static const Color teksRedupTerang = Color(0xFF6B6B6B);

  static const Color latarGelap = Color(0xFF0E0E0E);
  static const Color kartuGelap = Color(0xFF1A1A1A);
  static const Color abuGelap = Color(0xFF242424);
  static const Color garisGelap = Color(0xFF333333);
  static const Color teksRedupGelap = Color(0xFFA3A3A3);

  static const Color sale = Color(0xFFC62828); // badge diskon / harga coret / error
  static const Color sukses = Color(0xFF2E7D32);

  static ThemeData terang() => _buat(Brightness.light);
  static ThemeData gelap() => _buat(Brightness.dark);

  static ThemeData _buat(Brightness b) {
    final bool gelap = b == Brightness.dark;
    final Color latar = gelap ? latarGelap : putih;
    final Color utama = gelap ? const Color(0xFFF2F2F2) : hitam;
    final Color diAtasUtama = gelap ? hitam : putih;
    final Color garis = gelap ? garisGelap : garisTerang;
    final Color redup = gelap ? teksRedupGelap : teksRedupTerang;
    final RoundedRectangleBorder bentuk =
    RoundedRectangleBorder(borderRadius: BorderRadius.circular(2));

    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(2),
      borderSide: BorderSide(color: c, width: w),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: b,
      scaffoldBackgroundColor: latar,
      dividerColor: garis,
      colorScheme: ColorScheme(
        brightness: b,
        primary: utama,
        onPrimary: diAtasUtama,
        secondary: utama,
        onSecondary: diAtasUtama,
        error: sale,
        onError: putih,
        surface: latar,
        onSurface: utama,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: latar,
        foregroundColor: utama,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        shape: Border(bottom: BorderSide(color: garis)),
        titleTextStyle: TextStyle(
          color: utama,
          fontSize: 14,
          fontWeight: FontWeight.w700,
          letterSpacing: 2.5,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: utama,
          foregroundColor: diAtasUtama,
          disabledBackgroundColor: garis,
          disabledForegroundColor: redup,
          elevation: 0,
          shape: bentuk,
          textStyle: const TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.6),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: utama,
          side: BorderSide(color: utama),
          shape: bentuk,
          textStyle: const TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.6),
        ),
      ),
      textButtonTheme:
      TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: utama)),
      inputDecorationTheme: InputDecorationTheme(
        isDense: true,
        border: border(garis),
        enabledBorder: border(garis),
        focusedBorder: border(utama, 1.4),
        errorBorder: border(sale),
        focusedErrorBorder: border(sale, 1.4),
        labelStyle: TextStyle(color: redup, fontSize: 13),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
                (s) => s.contains(WidgetState.selected) ? utama : Colors.transparent),
        checkColor: WidgetStatePropertyAll(diAtasUtama),
        side: BorderSide(color: utama, width: 1.4),
      ),
      radioTheme: RadioThemeData(fillColor: WidgetStatePropertyAll(utama)),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) =>
        s.contains(WidgetState.selected) ? diAtasUtama : const Color(0xFF9E9E9E)),
        trackColor: WidgetStateProperty.resolveWith(
                (s) => s.contains(WidgetState.selected) ? utama : garis),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: utama),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: gelap ? kartuGelap : putih,
        surfaceTintColor: Colors.transparent,
      ),
    );
  }
}

// Pintasan warna yang otomatis mengikuti Light / Night Mode
extension WarnaMK on BuildContext {
  bool get gelap => Theme.of(this).brightness == Brightness.dark;
  Color get kartu => gelap ? MK.kartuGelap : MK.putih;
  Color get abu => gelap ? MK.abuGelap : MK.abuMuda;
  Color get garis => gelap ? MK.garisGelap : MK.garisTerang;
  Color get teksRedup => gelap ? MK.teksRedupGelap : MK.teksRedupTerang;
  Color get tombol => gelap ? const Color(0xFFF2F2F2) : MK.hitam;
  Color get teksTombol => gelap ? MK.hitam : MK.putih;
}