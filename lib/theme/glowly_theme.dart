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
  });

  static const blush = GlowlyPalette(
    id: 'blush',
    label: 'Warm Blush',
    brightness: Brightness.light,
    canvas: Color(0xFFFAF7F4),
    card: Color(0xFFFFFFFF),
    cardSoft: Color(0xFFF4EFEA),
    border: Color(0x1622181D),
    ink: Color(0xFF1A1417),
    inkMuted: Color(0xFF6F646A),
    btnDark: Color(0xFF1A1417),
    btnDarkText: Color(0xFFFAF7F4),
    accent: Color(0xFFD9467A),
    accentSoft: Color(0xFFFDEAF1),
    accentInk: Color(0xFF9E2452),
    success: Color(0xFF2F855A),
    successSoft: Color(0xFFE3F4EB),
    warn: Color(0xFFC27427),
    warnSoft: Color(0xFFFDF1E2),
  );

  static const ivory = GlowlyPalette(
    id: 'ivory',
    label: 'Ivory Linen',
    brightness: Brightness.light,
    canvas: Color(0xFFF5F2EC),
    card: Color(0xFFFFFFFF),
    cardSoft: Color(0xFFEEEAE2),
    border: Color(0x161C1917),
    ink: Color(0xFF1C1917),
    inkMuted: Color(0xFF70685F),
    btnDark: Color(0xFF1C1917),
    btnDarkText: Color(0xFFF5F2EC),
    accent: Color(0xFFB36A3A),
    accentSoft: Color(0xFFF6EAE0),
    accentInk: Color(0xFF7A4420),
    success: Color(0xFF357A54),
    successSoft: Color(0xFFE4F2E9),
    warn: Color(0xFFB36A3A),
    warnSoft: Color(0xFFF8ECE0),
  );

  static const midnight = GlowlyPalette(
    id: 'midnight',
    label: 'Midnight Ink',
    brightness: Brightness.dark,
    canvas: Color(0xFF110E12),
    card: Color(0xFF1A151D),
    cardSoft: Color(0xFF241D28),
    border: Color(0x1AFFF0F6),
    ink: Color(0xFFF6EFF3),
    inkMuted: Color(0xFFA597A1),
    btnDark: Color(0xFFF6EFF3),
    btnDarkText: Color(0xFF151017),
    accent: Color(0xFFF06899),
    accentSoft: Color(0x29F06899),
    accentInk: Color(0xFFFFA8C7),
    success: Color(0xFF52C488),
    successSoft: Color(0x2952C488),
    warn: Color(0xFFF0A358),
    warnSoft: Color(0x29F0A358),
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
        return isDark ? const Color(0x29EE9A60) : const Color(0xFFFDF0E6);
      case 'lavender':
        return isDark ? const Color(0x2E9E7CEB) : const Color(0xFFF1ECFD);
      case 'sky':
        return isDark ? const Color(0x2960A5F0) : const Color(0xFFE7F2FD);
      case 'sage':
        return isDark ? const Color(0x2952C488) : const Color(0xFFE8F5ED);
      case 'cream':
        return isDark ? const Color(0x26D6B982) : const Color(0xFFF8F3E8);
      default:
        return isDark ? const Color(0x29F06899) : const Color(0xFFFCE8F0);
    }
  }

  Color pastelFg(String name) {
    final isDark = brightness == Brightness.dark;
    switch (name) {
      case 'peach':
        return isDark ? const Color(0xFFFFE1C9) : const Color(0xFF593215);
      case 'lavender':
        return isDark ? const Color(0xFFE4D7FF) : const Color(0xFF362259);
      case 'sky':
        return isDark ? const Color(0xFFCFE6FF) : const Color(0xFF193A5C);
      case 'sage':
        return isDark ? const Color(0xFFCCF3DC) : const Color(0xFF1B472D);
      case 'cream':
        return isDark ? const Color(0xFFF5E6C8) : const Color(0xFF4A3921);
      default:
        return isDark ? const Color(0xFFFFD3E2) : const Color(0xFF541B31);
    }
  }

  TextStyle serif({double size = 26, bool italic = false, Color? color, FontWeight weight = FontWeight.w400}) {
    return GoogleFonts.instrumentSerif(
      fontSize: size,
      fontStyle: italic ? FontStyle.italic : FontStyle.normal,
      fontWeight: weight,
      color: color ?? ink,
      letterSpacing: -0.3,
      height: 1.08,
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
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: border),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: accent, width: 1.4),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: canvas.withValues(alpha: 0.92),
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: card,
        indicatorColor: accentSoft,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(color: selected ? accent : inkMuted, size: 22);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return GoogleFonts.plusJakartaSans(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? accent : inkMuted,
          );
        }),
      ),
    );
  }
}

Color parseHexColor(String hex, {Color fallback = const Color(0xFFD9467A)}) {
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
