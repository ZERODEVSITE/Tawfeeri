import 'package:flutter/material.dart';

/// Design tokens for TAWFEERI: a flat, high-contrast system.
///
///  * Dark: coal black background, white text.
///  * Light: soft grey-white background, black text.
///  * Petrol is the one action colour (buttons, selection, progress).
///  * Every surface is a single solid colour: no gradients, no glass.
class Tk {
  Tk._();

  /// Petrol: primary action colour in both themes.
  static const accent = Color(0xFF0B7A8A);
  static const accentDeep = Color(0xFF085F6C); // petrol for text/icons on light surfaces
  static const accentOnDark = Color(0xFF3CC8DA); // petrol for text/icons on dark surfaces

  /// Brand gold: used for the logo mark only.
  static const gold = Color(0xFFF2B84B);
  static const goldSoft = Color(0xFFFFE2A0);

  /// Label/icon colour placed on top of a solid petrol fill.
  static const onAccent = Color(0xFFFFFFFF);

  // Dark: coal black.
  static const bgDark = Color(0xFF080808);
  static const surfaceDark = Color(0xFF141414);
  static const raisedDark = Color(0xFF1F1F1F);
  static const borderDark = Color(0xFF2E2E2E);
  static const textDark = Color(0xFFFFFFFF);
  static const mutedDark = Color(0xFFA8A8A8);

  // Light: soft grey-white.
  static const bgLight = Color(0xFFF1F3F5);
  static const surfaceLight = Color(0xFFFFFFFF);
  static const raisedLight = Color(0xFFE7EBEE);
  static const borderLight = Color(0xFFD0D6DB);
  static const textLight = Color(0xFF050505);
  static const mutedLight = Color(0xFF4B555D);

  static const success = Color(0xFF1F8A4C);
  static const warning = Color(0xFFB36B00);
  static const error = Color(0xFFC62828);

  static const logoBackground = Color(0xFF080808);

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
    required this.cardFill,
    required this.cardBorder,
    required this.cardShadow,
  });

  final Color success, warning, danger, info, gold;
  final Color softBorder, mutedText;

  /// Solid fill for icon holders, idle chips and inset areas.
  final Color raised;

  /// Brand colour tuned for text and icons on the current surface.
  final Color accentText;

  /// Card body, card outline, and the faint card shadow (light theme only).
  final Color cardFill, cardBorder, cardShadow;

  static const light = SemanticColors(
    success: Tk.success, warning: Tk.warning, danger: Tk.error, info: Tk.accentDeep,
    gold: Tk.accentDeep, softBorder: Tk.borderLight, mutedText: Tk.mutedLight,
    raised: Tk.raisedLight, accentText: Tk.accentDeep,
    cardFill: Tk.surfaceLight, cardBorder: Tk.borderLight, cardShadow: Color(0x14000000),
  );
  static const dark = SemanticColors(
    success: Color(0xFF4FD18A), warning: Color(0xFFFFB534), danger: Color(0xFFFF6B63),
    info: Tk.accentOnDark, gold: Tk.accentOnDark, softBorder: Tk.borderDark, mutedText: Tk.mutedDark,
    raised: Tk.raisedDark, accentText: Tk.accentOnDark,
    cardFill: Tk.surfaceDark, cardBorder: Tk.borderDark, cardShadow: Color(0x00000000),
  );

  @override
  SemanticColors copyWith({
    Color? success, Color? warning, Color? danger, Color? info, Color? gold,
    Color? softBorder, Color? mutedText, Color? raised, Color? accentText,
    Color? cardFill, Color? cardBorder, Color? cardShadow,
  }) =>
      SemanticColors(
        success: success ?? this.success, warning: warning ?? this.warning, danger: danger ?? this.danger,
        info: info ?? this.info, gold: gold ?? this.gold, softBorder: softBorder ?? this.softBorder,
        mutedText: mutedText ?? this.mutedText, raised: raised ?? this.raised,
        accentText: accentText ?? this.accentText, cardFill: cardFill ?? this.cardFill,
        cardBorder: cardBorder ?? this.cardBorder, cardShadow: cardShadow ?? this.cardShadow,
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
      cardFill: Color.lerp(cardFill, other.cardFill, t)!, cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      cardShadow: Color.lerp(cardShadow, other.cardShadow, t)!,
    );
  }
}

extension ThemeCtx on BuildContext {
  SemanticColors get sem => Theme.of(this).extension<SemanticColors>()!;
  ColorScheme get cs => Theme.of(this).colorScheme;
  TextTheme get tt => Theme.of(this).textTheme;
}
