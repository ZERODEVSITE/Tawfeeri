import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tawfeeri/tokens.dart';

/// Arabic uses IBM Plex Sans Arabic, English uses Montserrat.
/// Font family is chosen from the active locale, so switching language
/// switches typography live.
class AppTheme {
  AppTheme._();

  static String fontFor(Locale l) => l.languageCode == 'ar' ? 'IBMPlexSansArabic' : 'Montserrat';

  /// System bars follow the theme so the status and navigation bars never
  /// show a mismatched strip at the top or bottom of the screen.
  static SystemUiOverlayStyle overlayFor(Brightness b) {
    final dark = b == Brightness.dark;
    final bg = dark ? Tk.bgDark : Tk.bgLight;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      statusBarBrightness: dark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: bg,
      systemNavigationBarDividerColor: bg,
      systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    );
  }

  static ThemeData light(Locale l) => _build(Brightness.light, l);
  static ThemeData dark(Locale l) => _build(Brightness.dark, l);

  static ThemeData _build(Brightness b, Locale l) {
    final isDark = b == Brightness.dark;
    final scheme = ColorScheme.fromSeed(seedColor: Tk.accent, brightness: b).copyWith(
      primary: isDark ? Tk.accentOnDark : Tk.accentDeep,
      onPrimary: Tk.onAccent,
      primaryContainer: Tk.accent,
      onPrimaryContainer: Tk.onAccent,
      secondary: isDark ? Tk.accentOnDark : Tk.accentDeep,
      onSecondary: Tk.onAccent,
      tertiary: isDark ? Tk.accentOnDark : Tk.accentDeep,
      surface: isDark ? Tk.surfaceDark : Tk.surfaceLight,
      surfaceTint: Colors.transparent,
      onSurface: isDark ? Tk.textDark : Tk.textLight,
      surfaceContainerLowest: isDark ? Tk.bgDark : Tk.bgLight,
      surfaceContainerLow: isDark ? Tk.surfaceDark : Tk.surfaceLight,
      surfaceContainer: isDark ? Tk.surfaceDark : Tk.surfaceLight,
      surfaceContainerHigh: isDark ? Tk.raisedDark : Tk.raisedLight,
      surfaceContainerHighest: isDark ? Tk.raisedDark : Tk.raisedLight,
      outline: isDark ? Tk.mutedDark : Tk.mutedLight,
      error: isDark ? const Color(0xFFF07A72) : Tk.error,
      outlineVariant: isDark ? Tk.borderDark : Tk.borderLight,
    );
    final sem = isDark ? SemanticColors.dark : SemanticColors.light;
    final font = fontFor(l);
    final base = ThemeData(
      brightness: b,
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: font,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );
    final radius = BorderRadius.circular(Tk.r20);

    return base.copyWith(
      scaffoldBackgroundColor: Colors.transparent,
      extensions: [sem],
      textTheme: base.textTheme
          .apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface, fontFamily: font)
          .copyWith(
            bodyLarge: base.textTheme.bodyLarge?.copyWith(fontSize: 16, height: 1.5),
            bodyMedium: base.textTheme.bodyMedium?.copyWith(fontSize: 14.5, height: 1.5),
            bodySmall: base.textTheme.bodySmall?.copyWith(fontSize: 13, height: 1.45),
            labelLarge: base.textTheme.labelLarge?.copyWith(fontSize: 14, height: 1.3),
          ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent, foregroundColor: scheme.onSurface, elevation: 0, scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: overlayFor(b),
        titleTextStyle: TextStyle(fontFamily: font, fontSize: 20, fontWeight: FontWeight.w600, color: scheme.onSurface),
      ),
      cardTheme: CardThemeData(
        color: sem.glassFill, elevation: 0, margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Tk.r28), side: BorderSide(color: sem.softBorder)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: sem.glassFill,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: TextStyle(fontFamily: font, color: sem.mutedText),
        labelStyle: TextStyle(fontFamily: font, color: sem.mutedText),
        floatingLabelStyle: TextStyle(fontFamily: font, color: sem.accentText, fontWeight: FontWeight.w600),
        errorStyle: TextStyle(fontFamily: font, color: scheme.error, fontSize: 12.5),
        border: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: sem.glassRim.withValues(alpha: 0.5))),
        enabledBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: sem.glassRim.withValues(alpha: 0.5))),
        focusedBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: scheme.primary, width: 1.6)),
        errorBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: scheme.error)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: Tk.accent, foregroundColor: Tk.onAccent,
          disabledBackgroundColor: sem.raised, disabledForegroundColor: sem.mutedText,
          minimumSize: const Size(64, 56), elevation: 0,
          shadowColor: Tk.accent,
          side: BorderSide(color: Colors.white.withValues(alpha: 0.7), width: 1.2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Tk.r28)),
          textStyle: TextStyle(fontFamily: font, fontWeight: FontWeight.w800, fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 56), shape: RoundedRectangleBorder(borderRadius: radius),
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: sem.glassRim, width: 1.2),
          textStyle: TextStyle(fontFamily: font, fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.transparent, surfaceTintColor: Colors.transparent,
        indicatorColor: Tk.accent, height: 72,
        labelTextStyle: WidgetStateProperty.resolveWith((st) => TextStyle(
          fontFamily: font, fontSize: 11.5,
          fontWeight: st.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: st.contains(WidgetState.selected) ? scheme.onSurface : sem.mutedText,
        )),
        iconTheme: WidgetStateProperty.resolveWith((st) =>
            IconThemeData(color: st.contains(WidgetState.selected) ? Tk.onAccent : sem.mutedText)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: isDark ? const Color(0xF21A2330) : const Color(0xF2F4F8FC),
        elevation: 24,
        shadowColor: isDark ? Colors.black : const Color(0xFF90A4BA),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Tk.r28 + 4),
          side: BorderSide(color: sem.glassRim.withValues(alpha: isDark ? 0.55 : 1), width: 1.4),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark ? const Color(0xF2141C27) : const Color(0xF2F2F6FA), showDragHandle: true,
        elevation: 24,
        shadowColor: isDark ? Colors.black : const Color(0xFF90A4BA),
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(Tk.r28 + 6)),
          side: BorderSide(color: sem.glassRim.withValues(alpha: isDark ? 0.55 : 1), width: 1.4),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((st) => st.contains(WidgetState.selected) ? Tk.onAccent : sem.mutedText),
        trackColor: WidgetStateProperty.resolveWith((st) => st.contains(WidgetState.selected) ? Tk.accent : sem.raised),
        trackOutlineColor: WidgetStateProperty.resolveWith(
            (st) => st.contains(WidgetState.selected) ? Colors.transparent : sem.mutedText),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: Tk.accent, foregroundColor: Tk.onAccent, elevation: 0, highlightElevation: 0,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: Tk.accent),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Tk.r12)),
        side: BorderSide(color: sem.softBorder),
        backgroundColor: sem.glassFill,
        selectedColor: Tk.accent,
        labelStyle: TextStyle(fontFamily: font, color: scheme.onSurface),
        secondaryLabelStyle: TextStyle(fontFamily: font, color: Tk.onAccent),
        checkmarkColor: Tk.onAccent,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: sem.accentText,
          textStyle: TextStyle(fontFamily: font, fontWeight: FontWeight.w700),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? Tk.textDark : Tk.textLight,
        contentTextStyle: TextStyle(fontFamily: font, color: isDark ? Tk.textLight : Tk.textDark, fontSize: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Tk.r20), side: BorderSide(color: Colors.white.withValues(alpha: 0.35))),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((st) => st.contains(WidgetState.selected) ? Tk.accent : Colors.transparent),
        checkColor: WidgetStateProperty.all(Tk.onAccent),
        side: BorderSide(color: sem.mutedText, width: 1.6),
      ),
      listTileTheme: ListTileThemeData(iconColor: sem.mutedText, textColor: scheme.onSurface),
      iconTheme: IconThemeData(color: scheme.onSurface),
      popupMenuTheme: PopupMenuThemeData(
        color: isDark ? const Color(0xF21A2330) : const Color(0xF2F4F8FC),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Tk.r20), side: BorderSide(color: sem.glassRim.withValues(alpha: 0.5))),
      ),
      dividerTheme: DividerThemeData(color: sem.softBorder, space: 1),
    );
  }
}
