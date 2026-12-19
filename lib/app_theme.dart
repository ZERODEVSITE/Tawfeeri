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
      primary: isDark ? Tk.accentOnDark : Tk.accent,
      onPrimary: isDark ? Tk.bgDark : Colors.white,
      primaryContainer: Tk.accent,
      onPrimaryContainer: Colors.white,
      secondary: isDark ? Tk.accentOnDark : Tk.accent,
      onSecondary: isDark ? Tk.bgDark : Colors.white,
      tertiary: isDark ? Tk.accentOnDark : Tk.accent,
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
    final bg = isDark ? Tk.bgDark : Tk.bgLight;
    final radius = BorderRadius.circular(Tk.r16);

    return base.copyWith(
      // Transparent: every route paints the glass backdrop (AppBackdrop) itself.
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
        color: scheme.surface, elevation: 0, margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Tk.r28), side: BorderSide(color: isDark ? const Color(0x33FFFFFF) : const Color(0x99FFFFFF), width: 1.2)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: isDark ? const Color(0x14FFFFFF) : const Color(0xB3FFFFFF),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: TextStyle(fontFamily: font, color: sem.mutedText),
        labelStyle: TextStyle(fontFamily: font, color: sem.mutedText),
        floatingLabelStyle: TextStyle(fontFamily: font, color: sem.accentText, fontWeight: FontWeight.w600),
        errorStyle: TextStyle(fontFamily: font, color: scheme.error, fontSize: 12.5),
        border: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: sem.softBorder)),
        enabledBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: sem.softBorder)),
        focusedBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: scheme.primary, width: 1.6)),
        errorBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: scheme.error)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: Tk.accent, foregroundColor: Colors.white,
          disabledBackgroundColor: sem.raised, disabledForegroundColor: sem.mutedText,
          minimumSize: const Size(64, 56),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Tk.r28)),
          textStyle: TextStyle(fontFamily: font, fontWeight: FontWeight.w800, fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 56), shape: RoundedRectangleBorder(borderRadius: radius),
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: isDark ? Tk.mutedDark : Tk.mutedLight, width: 1.2),
          textStyle: TextStyle(fontFamily: font, fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.transparent, surfaceTintColor: Colors.transparent,
        indicatorColor: isDark ? const Color(0x26FFFFFF) : const Color(0x99FFFFFF), height: 72,
        labelTextStyle: WidgetStateProperty.resolveWith((st) => TextStyle(
          fontFamily: font, fontSize: 11.5,
          fontWeight: st.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: st.contains(WidgetState.selected) ? scheme.onSurface : sem.mutedText,
        )),
        iconTheme: WidgetStateProperty.resolveWith((st) =>
            IconThemeData(color: st.contains(WidgetState.selected) ? scheme.onSurface : sem.mutedText)),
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
        trackColor: WidgetStateProperty.resolveWith((st) => st.contains(WidgetState.selected) ? Tk.accent : sem.raised),
        trackOutlineColor: WidgetStateProperty.resolveWith(
            (st) => st.contains(WidgetState.selected) ? Colors.transparent : sem.mutedText),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: Tk.accent, foregroundColor: Colors.white, elevation: 0, highlightElevation: 0,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: Tk.accent),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Tk.r12)),
        side: BorderSide(color: sem.softBorder),
        backgroundColor: isDark ? const Color(0x14FFFFFF) : const Color(0xB3FFFFFF),
        selectedColor: Tk.accent,
        labelStyle: TextStyle(fontFamily: font, color: scheme.onSurface),
        secondaryLabelStyle: TextStyle(fontFamily: font, color: Colors.white),
        checkmarkColor: Colors.white,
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Tk.r16)),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((st) => st.contains(WidgetState.selected) ? Tk.accent : Colors.transparent),
        checkColor: WidgetStateProperty.all(Colors.white),
        side: BorderSide(color: sem.mutedText, width: 1.6),
      ),
      listTileTheme: ListTileThemeData(iconColor: sem.mutedText, textColor: scheme.onSurface),
      iconTheme: IconThemeData(color: scheme.onSurface),
      popupMenuTheme: PopupMenuThemeData(color: scheme.surface, surfaceTintColor: Colors.transparent),
      dividerTheme: DividerThemeData(color: sem.softBorder, space: 1),
    );
  }
}
