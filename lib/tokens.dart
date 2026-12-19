import 'package:flutter/material.dart';

/// Design tokens for TAWFEERI — "Liquid Glass" system.
///
/// Palette is taken only from the reference artwork:
///  * deep midnight slate background (dark) / frosted steel-white (light)
///  * translucent silver glass surfaces with bright rim light
///  * warm gold for the brand mark and key accents
///  * soft mint green for "all good" status
class Tk {
  Tk._();

  /// Brand gold (logo, active states, key numbers).
  static const accent = Color(0xFFF2B84B);
  static const accentDeep = Color(0xFFB07A14); // gold readable on light glass
  static const accentOnDark = Color(0xFFF7C862);
  static const gold = Color(0xFFF2B84B);
  static const goldSoft = Color(0xFFFFE2A0);

  /// Text/icon colour placed on top of a solid gold fill.
  static const onAccent = Color(0xFF0B1119);

  // Dark: midnight slate (matches the reference background).
  static const bgDark = Color(0xFF0A1018);
  static const bgDarkTop = Color(0xFF141C27);
  static const bgDarkBottom = Color(0xFF06090E);
  static const surfaceDark = Color(0xFF151D28);
  static const raisedDark = Color(0xFF1E2835);
  static const borderDark = Color(0xFF3A4757);
  static const textDark = Color(0xFFF4F7FB);
  static const mutedDark = Color(0xFFA9B4C2);

  // Light: frosted steel, same hues lifted.
  static const bgLight = Color(0xFFE6ECF2);
  static const bgLightTop = Color(0xFFF2F6FA);
  static const bgLightBottom = Color(0xFFD3DCE6);
  static const surfaceLight = Color(0xFFFFFFFF);
  static const raisedLight = Color(0xFFEAF0F6);
  static const borderLight = Color(0xFFB9C5D3);
  static const textLight = Color(0xFF0B1119);
  static const mutedLight = Color(0xFF475364);

  static const success = Color(0xFF2E9B63);
  static const warning = Color(0xFFC88A12);
  static const error = Color(0xFFD2473F);

  static const logoBackground = Color(0xFF0A1018);

  // Glass ingredients.
  static const glassTintDark = Color(0x1FFFFFFF); // 12% white
  static const glassTintLight = Color(0x99FFFFFF); // 60% white
  static const rimDark = Color(0x66FFFFFF);
  static const rimLight = Color(0xCCFFFFFF);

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
    required this.glassFill,
    required this.glassRim,
    required this.glassShade,
  });

  final Color success, warning, danger, info, gold;
  final Color softBorder, mutedText;

  /// Neutral translucent fill for icon holders, idle chips and inset areas.
  final Color raised;

  /// Brand colour tuned for text and icons on the current surface.
  final Color accentText;

  /// Glass body tint, bright rim light, and the soft inner shade.
  final Color glassFill, glassRim, glassShade;

  static const light = SemanticColors(
    success: Tk.success, warning: Tk.warning, danger: Tk.error, info: Tk.accentDeep,
    gold: Tk.accentDeep, softBorder: Color(0x8CA3B4C7), mutedText: Tk.mutedLight,
    raised: Color(0x66FFFFFF), accentText: Tk.accentDeep,
    glassFill: Tk.glassTintLight, glassRim: Tk.rimLight, glassShade: Color(0x2290A4BA),
  );
  static const dark = SemanticColors(
    success: Color(0xFF6FD6A0), warning: Color(0xFFF0B93E), danger: Color(0xFFF2786F),
    info: Tk.accentOnDark, gold: Tk.accentOnDark, softBorder: Color(0x40FFFFFF), mutedText: Tk.mutedDark,
    raised: Color(0x1AFFFFFF), accentText: Tk.accentOnDark,
    glassFill: Tk.glassTintDark, glassRim: Tk.rimDark, glassShade: Color(0x33000000),
  );

  @override
  SemanticColors copyWith({
    Color? success, Color? warning, Color? danger, Color? info, Color? gold,
    Color? softBorder, Color? mutedText, Color? raised, Color? accentText,
    Color? glassFill, Color? glassRim, Color? glassShade,
  }) =>
      SemanticColors(
        success: success ?? this.success, warning: warning ?? this.warning, danger: danger ?? this.danger,
        info: info ?? this.info, gold: gold ?? this.gold, softBorder: softBorder ?? this.softBorder,
        mutedText: mutedText ?? this.mutedText, raised: raised ?? this.raised,
        accentText: accentText ?? this.accentText, glassFill: glassFill ?? this.glassFill,
        glassRim: glassRim ?? this.glassRim, glassShade: glassShade ?? this.glassShade,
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
      glassFill: Color.lerp(glassFill, other.glassFill, t)!, glassRim: Color.lerp(glassRim, other.glassRim, t)!,
      glassShade: Color.lerp(glassShade, other.glassShade, t)!,
    );
  }
}

extension ThemeCtx on BuildContext {
  SemanticColors get sem => Theme.of(this).extension<SemanticColors>()!;
  ColorScheme get cs => Theme.of(this).colorScheme;
  TextTheme get tt => Theme.of(this).textTheme;
}
