import 'package:flutter/material.dart';

/// Design tokens for TAWFEERI: matte near-black surfaces, one blue and its
/// deep navy partner (used together only for hero areas), no neon.
class Tk {
  Tk._();
  static const accent = Color(0xFF2F62FF);
  static const accentDeep = Color(0xFF0A1E5C);
  static const heroGradient = LinearGradient(
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
    colors: [accent, accentDeep],
  );
  static const forest = accent;
  static const forestDeep = Color(0xFF05070D); // logo background
  static const fresh = accent;
  static const gold = Color(0xFFB8913F); // logo gold (logo only)
  static const bgLight = Color(0xFFEEF1F7);
  static const bgDark = Color(0xFF030407);
  static const surfaceLight = Color(0xFFFFFFFF);
  static const surfaceDark = Color(0xFF111215);
  static const borderLight = Color(0xFFDDE2EC);
  static const borderDark = Color(0xFF23262D);
  static const textLight = Color(0xFF0A0F1F);
  static const textDark = Color(0xFFF2F4F8);
  static const mutedLight = Color(0xFF586075);
  static const mutedDark = Color(0xFF8E95A3);

  // Legacy names kept so every screen keeps compiling; all are flat now.
  static const mint = accent;
  static const mintSoft = accent;
  static const teal = accent;
  static const bgDeep = bgDark;
  static const bgGlow = surfaceDark;
  static const glassFill = surfaceDark;
  static const glassEdge = borderDark;
  static const success = Color(0xFF2E9E5B);
  static const warning = Color(0xFFD99A12);
  static const error = Color(0xFFD8473F);
  static const info = Color(0xFF2F7BC4);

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
  });
  final Color success, warning, danger, info, gold, softBorder, mutedText;

  static const light = SemanticColors(
    success: Tk.success, warning: Tk.warning, danger: Tk.error, info: Tk.info,
    gold: Color(0xFFB8913F), softBorder: Tk.borderLight, mutedText: Tk.mutedLight,
  );
  static const dark = SemanticColors(
    success: Color(0xFF58C98A), warning: Color(0xFFF0BE4A), danger: Color(0xFFF07A72),
    info: Color(0xFF6FA8E0), gold: Color(0xFFD6B062), softBorder: Tk.borderDark, mutedText: Tk.mutedDark,
  );

  @override
  SemanticColors copyWith({Color? success, Color? warning, Color? danger, Color? info, Color? gold, Color? softBorder, Color? mutedText}) =>
      SemanticColors(
        success: success ?? this.success, warning: warning ?? this.warning, danger: danger ?? this.danger,
        info: info ?? this.info, gold: gold ?? this.gold, softBorder: softBorder ?? this.softBorder,
        mutedText: mutedText ?? this.mutedText,
      );

  @override
  SemanticColors lerp(ThemeExtension<SemanticColors>? other, double t) {
    if (other is! SemanticColors) return this;
    return SemanticColors(
      success: Color.lerp(success, other.success, t)!, warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!, info: Color.lerp(info, other.info, t)!,
      gold: Color.lerp(gold, other.gold, t)!, softBorder: Color.lerp(softBorder, other.softBorder, t)!,
      mutedText: Color.lerp(mutedText, other.mutedText, t)!,
    );
  }
}

extension ThemeCtx on BuildContext {
  SemanticColors get sem => Theme.of(this).extension<SemanticColors>()!;
  ColorScheme get cs => Theme.of(this).colorScheme;
  TextTheme get tt => Theme.of(this).textTheme;
}
