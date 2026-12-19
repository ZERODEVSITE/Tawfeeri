import 'package:flutter/material.dart';

/// Design tokens for TAWFEERI: the "liquid glass" system.
///
/// Rules of the system:
///  * Surfaces are frosted glass: a soft white-to-transparent gradient with a
///    bright rim on the top edge and a faint one at the bottom.
///  * Dark mode is a deep blue-black, light mode is a cool pearl white.
///  * Teal [accent] is the only brand colour; green / amber / blue tints are
///    used only to tell categories apart (meal cards, status).
class Tk {
  Tk._();

  /// Brand fill. White text on it passes AA in both themes.
  static const accent = Color(0xFF1B7A82);

  /// Brand colour when used as text or an icon on a dark surface.
  static const accentOnDark = Color(0xFF8CE6DC);

  static const gold = Color(0xFFB8913F); // logo gold (logo only)
  static const onAccent = Color(0xFFFFFFFF);

  static const bgLight = Color(0xFFEDF1F5);
  static const bgDark = Color(0xFF06090D);
  static const surfaceLight = Color(0xFFF7F9FB);
  static const surfaceDark = Color(0xFF131920);
  static const raisedLight = Color(0xFFE3E9EF);
  static const raisedDark = Color(0xFF1C242D);
  static const borderLight = Color(0xFFC3CCD6);
  static const borderDark = Color(0xFF3A4551);
  static const textLight = Color(0xFF0B1118);
  static const textDark = Color(0xFFF3F6F9);
  static const mutedLight = Color(0xFF3F4A57);
  static const mutedDark = Color(0xFFB4BDC8);

  static const success = Color(0xFF18803F);
  static const warning = Color(0xFFA86A00);
  static const error = Color(0xFFC0352D);

  static const logoBackground = Color(0xFF05070D);

  // Category tints used on meal cards (same three hues as the design).
  static const tintGreen = Color(0xFF7DA35A);
  static const tintTeal = Color(0xFF3FA7A0);
  static const tintAmber = Color(0xFFD08B4C);

  static const r8 = 8.0, r12 = 12.0, r16 = 16.0, r20 = 20.0, r28 = 28.0;
  static const s4 = 4.0, s8 = 8.0, s12 = 12.0, s16 = 16.0, s20 = 20.0, s24 = 24.0, s32 = 32.0;
}

/// Semantic colors that adapt to brightness; read via `context.sem`.
@immutable
class SemanticColors extends ThemeExtension<SemanticColors> {
  const SemanticColors({
    required this.success,
    required this.warning,
    required this.danger,
    required this.info,
    required this.gold,
    required this.softBorder,
    required this.mutedText,
    required this.raised,
    required this.accentText,
  });

  /// Status colours are solid and are used as text, icon or outline colour.
  final Color success, warning, danger, info, gold;
  final Color softBorder, mutedText;

  /// Neutral fill for icon holders, idle chips and inset areas.
  final Color raised;

  /// The brand colour tuned for text and icons on the current surface.
  final Color accentText;

  static const light = SemanticColors(
    success: Tk.success, warning: Tk.warning, danger: Tk.error, info: Tk.accent,
    gold: Tk.gold, softBorder: Tk.borderLight, mutedText: Tk.mutedLight,
    raised: Tk.raisedLight, accentText: Tk.accent,
  );
  static const dark = SemanticColors(
    success: Color(0xFF5FE0A0), warning: Color(0xFFFFC95C), danger: Color(0xFFFF8A80),
    info: Tk.accentOnDark, gold: Color(0xFFE6C078), softBorder: Tk.borderDark, mutedText: Tk.mutedDark,
    raised: Tk.raisedDark, accentText: Tk.accentOnDark,
  );

  @override
  SemanticColors copyWith({
    Color? success, Color? warning, Color? danger, Color? info, Color? gold,
    Color? softBorder, Color? mutedText, Color? raised, Color? accentText,
  }) =>
      SemanticColors(
        success: success ?? this.success, warning: warning ?? this.warning, danger: danger ?? this.danger,
        info: info ?? this.info, gold: gold ?? this.gold, softBorder: softBorder ?? this.softBorder,
        mutedText: mutedText ?? this.mutedText, raised: raised ?? this.raised,
        accentText: accentText ?? this.accentText,
      );

  @override
  SemanticColors lerp(ThemeExtension<SemanticColors>? other, double t) {
    if (other is! SemanticColors) return this;
    return SemanticColors(
      success: Color.lerp(success, other.success, t)!, warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!, info: Color.lerp(info, other.info, t)!,
      gold: Color.lerp(gold, other.gold, t)!, softBorder: Color.lerp(softBorder, other.softBorder, t)!,
      mutedText: Color.lerp(mutedText, other.mutedText, t)!, raised: Color.lerp(raised, other.raised, t)!,
      accentText: Color.lerp(accentText, other.accentText, t)!,
    );
  }
}

extension ThemeCtx on BuildContext {
  SemanticColors get sem => Theme.of(this).extension<SemanticColors>()!;
  ColorScheme get cs => Theme.of(this).colorScheme;
  TextTheme get tt => Theme.of(this).textTheme;
}
