import 'package:flutter/material.dart';

/// Design tokens for TAWFEERI. Colors follow the master spec
/// (Forest Green / Fresh Green / Warm Gold) and the provided logo.
class Tk {
  Tk._();
  static const forest = Color(0xFF0B5D3B);
  static const forestDeep = Color(0xFF063B2B); // logo background
  static const fresh = Color(0xFF2FA866);
  static const gold = Color(0xFFD6B062); // logo gold
  static const bgLight = Color(0xFFF7F8F5);
  static const bgDark = Color(0xFF07140F);
  static const surfaceLight = Color(0xFFFFFFFF);
  static const surfaceDark = Color(0xFF0F211A);

  // Glass-dark dashboard palette (mint / teal glow).
  static const mint = Color(0xFF2EE6B6);
  static const mintSoft = Color(0xFF1FB892);
  static const teal = Color(0xFF14B8C4);
  static const bgDeep = Color(0xFF020B08);
  static const bgGlow = Color(0xFF0C3A2D);
  static const glassFill = Color(0xFF10261E);
  static const glassEdge = Color(0xFF1F5C4A);
  static const success = Color(0xFF2E9E5B);
  static const warning = Color(0xFFE0A21B);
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
    gold: Color(0xFFB8913F), softBorder: Color(0xFFE3E7DF), mutedText: Color(0xFF68736B),
  );
  static const dark = SemanticColors(
    success: Color(0xFF58C98A), warning: Color(0xFFF0BE4A), danger: Color(0xFFF07A72),
    info: Color(0xFF6FA8E0), gold: Tk.gold, softBorder: Color(0xFF2A3731), mutedText: Color(0xFF9DAAA2),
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
