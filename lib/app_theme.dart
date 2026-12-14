import 'package:flutter/material.dart';
import 'package:tawfeeri/tokens.dart';

/// Arabic uses IBM Plex Sans Arabic, English uses Montserrat.
/// Font family is chosen from the active locale, so switching language
/// switches typography live.
class AppTheme {
  AppTheme._();

  static String fontFor(Locale l) => l.languageCode == 'ar' ? 'IBMPlexSansArabic' : 'Montserrat';

  static ThemeData light(Locale l) => _build(Brightness.light, l);
  static ThemeData dark(Locale l) => _build(Brightness.dark, l);

  static ThemeData _build(Brightness b, Locale l) {
    final isDark = b == Brightness.dark;
    final scheme = ColorScheme.fromSeed(seedColor: Tk.forest, brightness: b).copyWith(
      primary: isDark ? Tk.mint : Tk.forest,
      onPrimary: isDark ? const Color(0xFF03211A) : Colors.white,
      secondary: Tk.fresh,
      tertiary: Tk.gold,
      surface: isDark ? Tk.surfaceDark : Tk.surfaceLight,
      onSurface: isDark ? const Color(0xFFEAF5F0) : const Color(0xFF16201A),
      error: isDark ? const Color(0xFFF07A72) : Tk.error,
      outlineVariant: isDark ? const Color(0xFF1C4A3B) : const Color(0xFFE3E7DF),
    );
    final sem = isDark ? SemanticColors.dark : SemanticColors.light;
    final font = fontFor(l);
    final base = ThemeData(brightness: b, useMaterial3: true, colorScheme: scheme, fontFamily: font);
    final bg = isDark ? Tk.bgDark : Tk.bgLight;
    final radius = BorderRadius.circular(Tk.r16);

    return base.copyWith(
      scaffoldBackgroundColor: bg,
      extensions: [sem],
      textTheme: base.textTheme.apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface, fontFamily: font),
      appBarTheme: AppBarTheme(
        backgroundColor: bg, foregroundColor: scheme.onSurface, elevation: 0, scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(fontFamily: font, fontSize: 20, fontWeight: FontWeight.w600, color: scheme.onSurface),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface, elevation: 0, margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Tk.r28), side: BorderSide(color: sem.softBorder)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: isDark ? Tk.mint.withValues(alpha: 0.06) : scheme.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: sem.softBorder)),
        enabledBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: sem.softBorder)),
        focusedBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: scheme.primary, width: 1.6)),
        errorBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: scheme.error)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52), shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: TextStyle(fontFamily: font, fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52), shape: RoundedRectangleBorder(borderRadius: radius),
          side: BorderSide(color: sem.softBorder),
          textStyle: TextStyle(fontFamily: font, fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? const Color(0xFF081811) : scheme.surface, surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primary.withValues(alpha: isDark ? 0.18 : 0.14), height: 72,
        labelTextStyle: WidgetStateProperty.resolveWith((st) => TextStyle(
          fontFamily: font, fontSize: 11.5,
          fontWeight: st.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: st.contains(WidgetState.selected) ? scheme.primary : sem.mutedText,
        )),
        iconTheme: WidgetStateProperty.resolveWith((st) =>
            IconThemeData(color: st.contains(WidgetState.selected) ? scheme.primary : sem.mutedText)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Tk.r28)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface, showDragHandle: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Tk.r28))),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Tk.r12)),
        side: BorderSide(color: sem.softBorder),
      ),
      dividerTheme: DividerThemeData(color: sem.softBorder, space: 1),
    );
  }
}
