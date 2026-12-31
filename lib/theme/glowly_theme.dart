import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class GlowlyPalette {
  final String id;
  final String label;
  final Brightness brightness;
  final Color canvas;
  final Color card;
  final Color cardSoft;
  final Color border;
  final Color ink;
  final Color inkMuted;
  final Color btnDark;
  final Color btnDarkText;
  final Color accent;
  final Color accentSoft;
  final Color accentInk;
  final Color success;
  final Color successSoft;
  final Color warn;
  final Color warnSoft;

  // Signature Mintday-inspired tinted card tokens
  final Color mintCard;
  final Color mintCardDeep;
  final Color mintInk;
  final Color skyCard;
  final Color skyAccent;
  final Color skyBarMuted;
  final Color peachCard;
  final Color peachInk;
  final Color navActivePill;
  final Color navActiveInk;

  const GlowlyPalette({
    required this.id,
    required this.label,
    required this.brightness,
    required this.canvas,
    required this.card,
    required this.cardSoft,
    required this.border,
    required this.ink,
    required this.inkMuted,
    required this.btnDark,
    required this.btnDarkText,
    required this.accent,
    required this.accentSoft,
    required this.accentInk,
    required this.success,
    required this.successSoft,
    required this.warn,
    required this.warnSoft,
    required this.mintCard,
    required this.mintCardDeep,
    required this.mintInk,
    required this.skyCard,
    required this.skyAccent,
    required this.skyBarMuted,
    required this.peachCard,
    required this.peachInk,
    required this.navActivePill,
    required this.navActiveInk,
  });

  /// Default light Mintday signature palette (stored as 'blush' in Firestore schema)
  static const blush = GlowlyPalette(
    id: 'blush',
    label: 'Mintday Light',
    brightness: Brightness.light,
    canvas: Color(0xFFFAFBF9),
    card: Color(0xFFFFFFFF),
    cardSoft: Color(0xFFF2F4F2),
    border: Color(0x120F2419),
    ink: Color(0xFF101D17),
    inkMuted: Color(0xFF6B7770),
    btnDark: Color(0xFF0E251B),
    btnDarkText: Color(0xFFFFFFFF),
    accent: Color(0xFF2C8A5B),
    accentSoft: Color(0xFFDDF5E4),
    accentInk: Color(0xFF144D31),
    success: Color(0xFF2A8558),
    successSoft: Color(0xFFD9F3E1),
    warn: Color(0xFFD97736),
    warnSoft: Color(0xFFFFEBD9),
    mintCard: Color(0xFFC8F29A),
    mintCardDeep: Color(0xFFB3E87E),
    mintInk: Color(0xFF112A1C),
    skyCard: Color(0xFFD1E6FF),
    skyAccent: Color(0xFF2563EB),
    skyBarMuted: Color(0xFF9AC5FD),
    peachCard: Color(0xFFFFDBC2),
    peachInk: Color(0xFF2B1B12),
    navActivePill: Color(0xFFDDF5D5),
    navActiveInk: Color(0xFF1C6B42),
  );

  /// Warm Peach / Cream alternative light theme (stored as 'ivory')
  static const ivory = GlowlyPalette(
    id: 'ivory',
    label: 'Warm Peach',
    brightness: Brightness.light,
    canvas: Color(0xFFFCF9F5),
    card: Color(0xFFFFFFFF),
    cardSoft: Color(0xFFF5EFE8),
    border: Color(0x142A1E15),
    ink: Color(0xFF1C1613),
    inkMuted: Color(0xFF766A61),
    btnDark: Color(0xFF1D1A17),
    btnDarkText: Color(0xFFFFFFFF),
    accent: Color(0xFFD46A3C),
    accentSoft: Color(0xFFFFE6D6),
    accentInk: Color(0xFF7E3818),
    success: Color(0xFF2D8256),
    successSoft: Color(0xFFDDF3E5),
    warn: Color(0xFFC96F28),
    warnSoft: Color(0xFFFDEBD8),
    mintCard: Color(0xFFD4F2B3),
    mintCardDeep: Color(0xFFBEE796),
    mintInk: Color(0xFF1A2E1A),
    skyCard: Color(0xFFD9E9FF),
    skyAccent: Color(0xFF2563EB),
    skyBarMuted: Color(0xFFA7CBFD),
    peachCard: Color(0xFFFFD8BD),
    peachInk: Color(0xFF331D11),
    navActivePill: Color(0xFFFFE7D4),
    navActiveInk: Color(0xFF9E4820),
  );

  /// Deep Forest Night theme (stored as 'midnight')
  static const midnight = GlowlyPalette(
    id: 'midnight',
    label: 'Midnight Forest',
    brightness: Brightness.dark,
    canvas: Color(0xFF0E1411),
    card: Color(0xFF161F1B),
    cardSoft: Color(0xFF1F2B25),
    border: Color(0x1AE4F5EA),
    ink: Color(0xFFF2F7F4),
    inkMuted: Color(0xFF93A69B),
    btnDark: Color(0xFFC8F29A),
    btnDarkText: Color(0xFF0D2016),
    accent: Color(0xFF56D490),
    accentSoft: Color(0x2856D490),
    accentInk: Color(0xFFB5F7D2),
    success: Color(0xFF56D490),
    successSoft: Color(0x2856D490),
    warn: Color(0xFFF5A764),
    warnSoft: Color(0x28F5A764),
    mintCard: Color(0xFF1E3824),
    mintCardDeep: Color(0xFF172D1C),
    mintInk: Color(0xFFD8F9B8),
    skyCard: Color(0xFF182A40),
    skyAccent: Color(0xFF60A5FA),
    skyBarMuted: Color(0xFF2B4B72),
    peachCard: Color(0xFF382419),
    peachInk: Color(0xFFFFE0CB),
    navActivePill: Color(0x2C56D490),
    navActiveInk: Color(0xFF8BEFB6),
  );

  static GlowlyPalette of(String id) {
    switch (id) {
      case 'ivory':
        return ivory;
      case 'midnight':
        return midnight;
      default:
        return blush;
    }
  }

  Color pastelBg(String name) {
    final isDark = brightness == Brightness.dark;
    switch (name) {
      case 'peach':
        return isDark ? const Color(0x33F29B63) : const Color(0xFFFFE6D4);
      case 'lavender':
        return isDark ? const Color(0x339F82F0) : const Color(0xFFEEE8FE);
      case 'sky':
        return isDark ? const Color(0x335AA2F5) : const Color(0xFFD9EBFF);
      case 'sage':
        return isDark ? const Color(0x3356D490) : const Color(0xFFDDF5E4);
      case 'cream':
        return isDark ? const Color(0x33DEC389) : const Color(0xFFF9F1DC);
      default:
        return isDark ? const Color(0x3356D490) : const Color(0xFFE3F7D0);
    }
  }

  Color pastelFg(String name) {
    final isDark = brightness == Brightness.dark;
    switch (name) {
      case 'peach':
        return isDark ? const Color(0xFFFFE1C9) : const Color(0xFF4D2912);
      case 'lavender':
        return isDark ? const Color(0xFFE5DAFF) : const Color(0xFF35215C);
      case 'sky':
        return isDark ? const Color(0xFFCFE6FF) : const Color(0xFF14355E);
      case 'sage':
        return isDark ? const Color(0xFFCCF5DC) : const Color(0xFF14472D);
      case 'cream':
        return isDark ? const Color(0xFFF5E6C8) : const Color(0xFF4A3921);
      default:
        return isDark ? const Color(0xFFD7F8BE) : const Color(0xFF173D24);
    }
  }

  /// Crisp geometric Mintday display headline style (keeps method name for all screens)
  TextStyle serif({double size = 26, bool italic = false, Color? color, FontWeight weight = FontWeight.w800}) {
    return GoogleFonts.plusJakartaSans(
      fontSize: size >= 34 ? size - 4 : size,
      fontStyle: italic ? FontStyle.italic : FontStyle.normal,
      fontWeight: weight == FontWeight.w400 ? FontWeight.w800 : weight,
      color: color ?? ink,
      letterSpacing: size >= 24 ? -0.9 : -0.4,
      height: 1.12,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// Oversized tabular balance & KPI numerals matching Mintday
  TextStyle amount({double size = 32, Color? color, FontWeight weight = FontWeight.w800}) {
    return GoogleFonts.plusJakartaSans(
      fontSize: size,
      fontWeight: weight,
      color: color ?? ink,
      letterSpacing: -1.1,
      height: 1.05,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// Small tracked uppercase eyebrow (e.g. YOUR DAILY RHYTHM, MONTHLY SPENDING)
  TextStyle eyebrow({Color? color}) {
    return GoogleFonts.plusJakartaSans(
      fontSize: 10.5,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.1,
      color: color ?? inkMuted,
    );
  }

  ThemeData toThemeData() {
    final baseText = GoogleFonts.plusJakartaSansTextTheme(
      brightness == Brightness.dark ? ThemeData.dark().textTheme : ThemeData.light().textTheme,
    ).apply(bodyColor: ink, displayColor: ink);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: canvas,
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        brightness: brightness,
        surface: card,
        primary: accent,
      ),
      textTheme: baseText,
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: border),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardSoft,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: accent, width: 1.5),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: canvas,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
    );
  }
}

Color parseHexColor(String hex, {Color fallback = const Color(0xFF2C8A5B)}) {
  final clean = hex.replaceAll('#', '').trim();
  if (clean.length == 6) {
    final v = int.tryParse('FF$clean', radix: 16);
    if (v != null) return Color(v);
  } else if (clean.length == 8) {
    final v = int.tryParse(clean, radix: 16);
    if (v != null) return Color(v);
  }
  return fallback;
}

const Map<String, String> kPresetAssetPaths = {
  'desk': 'assets/images/desk.jpg',
  'paris': 'assets/images/paris.jpg',
  'milan': 'assets/images/milan.jpg',
  'santorini': 'assets/images/santorini.jpg',
  'oats': 'assets/images/oats.jpg',
  'lifestyle': 'assets/images/lifestyle.jpg',
  'shop': 'assets/images/shop.jpg',
  'lisbon': 'assets/images/lisbon.jpg',
  'bowl': 'assets/images/bowl.jpg',
};
