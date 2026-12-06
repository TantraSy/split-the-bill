import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Palet berbasis Neutral #0F172A (slate) + satu aksen violet + lime untuk status "lunas".
class C {
  static const bg = Color(0xFF0F172A);
  static const surface = Color(0xFF1E293B);
  static const surface2 = Color(0xFF273449);
  static const line = Color(0xFF334155);
  static const text = Color(0xFFF8FAFC);
  static const muted = Color(0xFF94A3B8);
  static const primary = Color(0xFF7C5CFF);
  static const primaryDeep = Color(0xFF4F46E5);
  static const primarySoft = Color(0xFFB9ABFF);
  static const lime = Color(0xFFA3E635);
  static const amber = Color(0xFFFBBF24);
  static const danger = Color(0xFFF87171);

  static const gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryDeep, primary],
  );
}

/// Warna dengan alpha (0..1).
Color a(Color c, double o) => c.withAlpha((o * 255).round());

InputDecoration fieldDecoration(String hint, {String? prefix, String? suffix}) {
  OutlineInputBorder b(Color c, double w) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: c, width: w),
      );
  return InputDecoration(
    hintText: hint,
    prefixText: prefix,
    suffixText: suffix,
    counterText: '',
    filled: true,
    fillColor: C.surface2,
    hintStyle: const TextStyle(color: C.muted),
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    border: b(Colors.transparent, 0),
    enabledBorder: b(Colors.transparent, 0),
    focusedBorder: b(C.primary, 1.5),
  );
}

ThemeData buildTheme() {
  final base = ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,
    scaffoldBackgroundColor: C.bg,
    colorScheme: ColorScheme.dark(
      primary: C.primary,
      secondary: C.lime,
      secondaryContainer: a(C.primary, .3),
      onSecondaryContainer: C.text,
      surface: C.surface,
      onSurface: C.text,
      error: C.danger,
    ),
  );
  final tt = GoogleFonts.plusJakartaSansTextTheme(base.textTheme)
      .apply(bodyColor: C.text, displayColor: C.text);
  return base.copyWith(
    textTheme: tt,
    appBarTheme: AppBarTheme(
      backgroundColor: C.bg,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: tt.titleMedium
          ?.copyWith(fontWeight: FontWeight.w700, fontSize: 17, color: C.text),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: C.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: C.line,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: C.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: C.surface2,
      contentTextStyle: const TextStyle(color: C.text),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}
