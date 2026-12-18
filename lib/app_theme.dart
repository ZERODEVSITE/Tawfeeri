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
    final scheme = ColorScheme.fromSeed(seedColor: Tk.accent, brightness: b).copyWith(
      primary: Tk.accent,
      onPrimary: Colors.white,
      primaryContainer: Tk.accent,
      onPrimaryContainer: Colors.white,
      secondary: Tk.accent,
      onSecondary: Colors.white,
      tertiary: Tk.accent,
      surface: isDark ? Tk.surfaceDark : Tk.surfaceLight,
      surfaceTint: Colors.transparent,
      onSurface: isDark ? Tk.textDark : Tk.textLight,
      surfaceContainerLowest: isDark ? Tk.bgDark : Tk.bgLight,
      surfaceContainerLow: isDark ? Tk.surfaceDark : Tk.surfaceLight,
      surfaceContainer: isDark ? Tk.surfaceDark : Tk.surfaceLight,
      surfaceContainerHigh: isDark ? Tk.surfaceDark : Tk.surfaceLight,
      surfaceContainerHighest: isDark ? Tk.surfaceDark : Tk.surfaceLight,
      error: isDark ? const Color(0xFFF07A72) : Tk.error,
      outlineVariant: isDark ? Tk.borderDark : Tk.borderLight,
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
        filled: true, fillColor: scheme.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: sem.softBorder)),
        enabledBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: sem.softBorder)),
        focusedBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: scheme.primary, width: 1.6)),
        errorBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: scheme.error)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: Tk.accent, foregroundColor: Colors.white,
          minimumSize: const Size(64, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Tk.r28),
            side: isDark ? BorderSide(color: Colors.white.withValues(alpha: 0.2)) : BorderSide.none,
          ),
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
        backgroundColor: scheme.surface, surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primary.withValues(alpha: isDark ? 0.22 : 0.14), height: 72,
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
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((st) => st.contains(WidgetState.selected) ? Colors.white : sem.mutedText),
        trackColor: WidgetStateProperty.resolveWith((st) => st.contains(WidgetState.selected) ? Tk.accent : sem.softBorder),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: Tk.accent, foregroundColor: Colors.white, elevation: 0, highlightElevation: 0,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: Tk.accent),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Tk.r12)),
        side: BorderSide(color: sem.softBorder),
      ),
      dividerTheme: DividerThemeData(color: sem.softBorder, space: 1),
    );
  }
}
