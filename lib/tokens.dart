import 'package:flutter/material.dart';

/// Design tokens for TAWFEERI.
///
/// Rules of the system:
///  * One brand colour ([accent]) used as a solid fill, never as a gradient.
///  * Every surface is a flat neutral. No tints of the brand colour are
///    laid over a neutral, so two shades of one hue never sit together.
///  * Dark mode is a calm graphite, not pure black, so text does not glare.
class Tk {
  Tk._();

  /// Brand fill. White text on it passes AA in both themes.
  static const accent = Color(0xFF2D5BE3);

  /// Brand colour when used as text or an icon on a dark surface.
  static const accentOnDark = Color(0xFF7B9BFF);

  static const gold = Color(0xFFB8913F); // logo gold (logo only)
  static const onAccent = Color(0xFFFFFFFF);

  static const bgLight = Color(0xFFF2F3F6);
  static const bgDark = Color(0xFF0A0B0E);
  static const surfaceLight = Color(0xFFFFFFFF);
  static const surfaceDark = Color(0xFF14161A);
  static const raisedLight = Color(0xFFE9EBF0);
  static const raisedDark = Color(0xFF1D2026);
  static const borderLight = Color(0xFFD3D7DF);
  static const borderDark = Color(0xFF2B2F37);
  static const textLight = Color(0xFF0E1116);
  static const textDark = Color(0xFFEEF0F4);
  static const mutedLight = Color(0xFF4F5664);
  static const mutedDark = Color(0xFFA0A7B3);

  static const success = Color(0xFF1E8A4C);
  static const warning = Color(0xFFB97800);
  static const error = Color(0xFFC93A32);

  static const logoBackground = Color(0xFF05070D);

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
    success: Color(0xFF4CC585), warning: Color(0xFFF0B93E), danger: Color(0xFFF2786F),
    info: Tk.accentOnDark, gold: Color(0xFFD6B062), softBorder: Tk.borderDark, mutedText: Tk.mutedDark,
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
