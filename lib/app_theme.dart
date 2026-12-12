import 'package:flutter/material.dart';

// ─── Palet warna ────────────────────────────────────────────────────────────
const Color kCoklat900 = Color(0xFF3E2723);
const Color kCoklat700 = Color(0xFF5D4037);
const Color kCoklat500 = Color(0xFF795548);
const Color kCoklat300 = Color(0xFFA1887F);
const Color kCoklat200 = Color(0xFFBCAAA4);
const Color kCoklat100 = Color(0xFFD7CCC8);
const Color kKrem50    = Color(0xFFFDF6EC);
const Color kKrem100   = Color(0xFFF5E6C8);
const Color kEmas      = Color(0xFFC8973A);
const Color kEmasLight = Color(0xFFE8C06A);

// ─── Warna aksen tiap motif (untuk kartu katalog) ───────────────────────────
const Map<String, Color> kMotifColors = {
  'bali':           Color(0xFFF57C00),
  'betawi':         Color(0xFFC62828),
  'cendrawasih':    Color(0xFF1565C0),
  'dayak':          Color(0xFF2E7D32),
  'geblek_renteng': Color(0xFF6D4C41),
  'ikat_celup':     Color(0xFF7B1FA2),
  'insang':         Color(0xFF00695C),
  'kawung':         Color(0xFF5D4037),
  'lasem':          Color(0xFF880E4F),
  'megamendung':    Color(0xFF1A237E),
  'pala':           Color(0xFF33691E),
  'parang':         Color(0xFF4E342E),
  'poleng':         Color(0xFF37474F),
  'sekar_jagad':    Color(0xFF4A148C),
  'tambal':         Color(0xFF5D4037),
};

// ─── Ikon tiap motif ─────────────────────────────────────────────────────────
const Map<String, IconData> kMotifIcons = {
  'bali':           Icons.local_florist_rounded,
  'betawi':         Icons.theater_comedy_rounded,
  'cendrawasih':    Icons.air_rounded,
  'dayak':          Icons.park_rounded,
  'geblek_renteng': Icons.all_inclusive_rounded,
  'ikat_celup':     Icons.palette_rounded,
  'insang':         Icons.water_rounded,
  'kawung':         Icons.radio_button_unchecked_rounded,
  'lasem':          Icons.spa_rounded,
  'megamendung':    Icons.cloud_rounded,
  'pala':           Icons.eco_rounded,
  'parang':         Icons.bolt_rounded,
  'poleng':         Icons.grid_4x4_rounded,
  'sekar_jagad':    Icons.yard_rounded,
  'tambal':         Icons.extension_rounded,
};

// ─── Theme aplikasi ──────────────────────────────────────────────────────────
ThemeData buildAppTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: kCoklat700,
      brightness: Brightness.light,
    ),
    scaffoldBackgroundColor: kKrem50,
    cardTheme: CardThemeData(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: kKrem100, width: 1.5),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: kCoklat900,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
  );
}
