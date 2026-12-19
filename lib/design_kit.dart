import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:tawfeeri/app_theme.dart';
import 'package:tawfeeri/tokens.dart';

/// Visual building blocks for the TAWFEERI "Liquid Glass" design.
/// Design only: no data or business logic lives here.

// ─────────────────────────────────────────────────────────────────────────
// Backdrop
// ─────────────────────────────────────────────────────────────────────────

class _BackdropScope extends InheritedWidget {
  const _BackdropScope({required super.child});
  @override
  bool updateShouldNotify(_BackdropScope oldWidget) => false;
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter(this.dark);
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark ? const [Tk.bgDarkTop, Tk.bgDark, Tk.bgDarkBottom] : const [Tk.bgLightTop, Tk.bgLight, Tk.bgLightBottom],
          stops: const [0, 0.5, 1],
        ).createShader(rect),
    );
    // Two soft light pools so the glass always has something to refract.
    void pool(Offset c, double r, Color col) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(colors: [col, col.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    pool(Offset(size.width * 0.85, size.height * 0.12), size.width * 0.85,
        dark ? const Color(0x2A5F7FA3) : const Color(0x99FFFFFF));
    pool(Offset(size.width * 0.05, size.height * 0.78), size.width * 0.9,
        dark ? const Color(0x1F3D5C80) : const Color(0x66A9BBCE));
  }

  @override
  bool shouldRepaint(_BackdropPainter old) => old.dark != dark;
}

/// Page background: midnight slate (dark) or frosted steel (light) with soft
/// light pools. It is painted once at the app root; nested uses pass through.
class AppBackdrop extends StatelessWidget {
  const AppBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (context.getInheritedWidgetOfExactType<_BackdropScope>() != null) return child;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return _BackdropScope(
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(child: CustomPaint(painter: _BackdropPainter(dark))),
          child,
        ],
      ),
    );
  }
}

/// Same backdrop but always dark (splash screen).
class AppBackdropAlways extends StatelessWidget {
  const AppBackdropAlways({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Theme(
        data: AppTheme.dark(Localizations.localeOf(context)),
        child: Builder(
          builder: (ctx) => Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(child: CustomPaint(painter: _BackdropPainter(true))),
              child,
            ],
          ),
        ),
      );
}

/// Picks the brand colour variant that reads well as text or an icon on the
/// current surface; every other colour passes through unchanged.
Color readableOn(BuildContext context, Color c) => c == Tk.accent ? context.sem.accentText : c;

// ─────────────────────────────────────────────────────────────────────────
// Liquid shape: a rounded rectangle whose rim ripples like water
// ─────────────────────────────────────────────────────────────────────────

/// Global switch for the looping water animations (widget tests turn it off
/// so `pumpAndSettle` can finish).
class LiquidMotion {
  LiquidMotion._();
  static bool enabled = true;
}

class _LiquidShape {
  Size _size = Size.zero;
  double _radius = -1;
  final List<Offset> _pts = [];
  final List<Offset> _nrm = [];
  List<Offset> last = const [];
  static const int n = 96;

  void _prepare(Size size, double radius) {
    if (size == _size && radius == _radius && _pts.isNotEmpty) return;
    _size = size;
    _radius = radius;
    _pts.clear();
    _nrm.clear();
    final r = math.min(radius, size.shortestSide / 2);
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(r)));
    final m = path.computeMetrics().first;
    for (var i = 0; i < n; i++) {
      final tg = m.getTangentForOffset(m.length * i / n)!;
      _pts.add(tg.position);
      _nrm.add(Offset(tg.vector.dy, -tg.vector.dx));
    }
  }

  double wobble(int i, double t, double seed) {
    final u = i / n * 2 * math.pi;
    final ph = t * 2 * math.pi;
    return math.sin(u * 3 + ph + seed) * 0.55 + math.sin(u * 5 - ph * 2 + seed * 1.7) * 0.3 + math.sin(u * 9 + ph * 3 + seed * 0.6) * 0.15;
  }

  Path path(Size size, double radius, double t, double amp, double seed) {
    _prepare(size, radius);
    final out = <Offset>[];
    for (var i = 0; i < n; i++) {
      out.add(_pts[i] + _nrm[i] * (wobble(i, t, seed) * amp));
    }
    last = out;
    Offset mid(Offset a, Offset b) => Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
    final p = Path();
    final s = mid(out[n - 1], out[0]);
    p.moveTo(s.dx, s.dy);
    for (var i = 0; i < n; i++) {
      final c = out[i];
      final e = mid(out[i], out[(i + 1) % n]);
      p.quadraticBezierTo(c.dx, c.dy, e.dx, e.dy);
    }
    p.close();
    return p;
  }

  Offset bead(double frac, double outward) {
    final i = (frac * n).floor() % n;
    final base = last.isEmpty ? _pts[i] : last[i];
    return base + _nrm[i] * outward;
  }
}

class _LiquidPainter extends CustomPainter {
  _LiquidPainter({
    required Listenable repaint,
    required this.shape,
    required this.anim,
    required this.dark,
    required this.radius,
    required this.amp,
    required this.seed,
    required this.beads,
    required this.rimBoost,
  }) : super(repaint: repaint);

  final _LiquidShape shape;
  final Animation<double> anim;
  final bool dark;
  final double radius, amp, seed;
  final List<double> beads;
  final double rimBoost;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final path = shape.path(size, radius, anim.value, amp, seed);

    // Soft drop shadow under the glass.
    canvas.drawPath(
      path.shift(const Offset(0, 10)),
      Paint()
        ..color = dark ? const Color(0x59000000) : const Color(0x3390A4BA)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );

    // Glass body.
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark ? const [Color(0x2EFFFFFF), Color(0x0DFFFFFF), Color(0x1AFFFFFF)] : const [Color(0xB3FFFFFF), Color(0x66FFFFFF), Color(0x8CFFFFFF)],
          stops: const [0, 0.55, 1],
        ).createShader(rect),
    );

    canvas.save();
    canvas.clipPath(path);
    // Top specular sheen.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height * 0.5),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white.withValues(alpha: dark ? 0.13 : 0.45), Colors.white.withValues(alpha: 0)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height * 0.5)),
    );
    // Inner rim glow: the thick bright edge of a water droplet.
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..color = Colors.white.withValues(alpha: (dark ? 0.16 : 0.5) * rimBoost)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.restore();

    // Sharp rim light: bright at the top-left, fading to the bottom-right.
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: (dark ? 0.85 : 1.0)),
            Colors.white.withValues(alpha: dark ? 0.22 : 0.6),
            Colors.white.withValues(alpha: dark ? 0.55 : 0.9),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(rect),
    );

    // Droplets clinging to the rim.
    for (var k = 0; k < beads.length; k++) {
      final r = 3.0 + (k % 3) * 1.6;
      final c = shape.bead(beads[k], r * 0.9);
      canvas.drawCircle(c, r, Paint()..color = Colors.white.withValues(alpha: dark ? 0.10 : 0.35));
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = Colors.white.withValues(alpha: dark ? 0.6 : 0.95),
      );
      canvas.drawCircle(c.translate(-r * 0.35, -r * 0.35), r * 0.28, Paint()..color = Colors.white.withValues(alpha: 0.95));
    }
  }

  @override
  bool shouldRepaint(_LiquidPainter old) => old.dark != dark || old.radius != radius || old.amp != amp;
}

/// A glass panel with a living, rippling water rim (the hero cards of the app).
class LiquidCard extends StatefulWidget {
  const LiquidCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(22),
    this.radius = 34,
    this.amplitude = 3.4,
    this.seed = 0,
    this.beads = const [0.06, 0.41, 0.77],
    this.period = const Duration(seconds: 9),
  });
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double radius, amplitude, seed;
  final List<double> beads;
  final Duration period;

  @override
  State<LiquidCard> createState() => _LiquidCardState();
}

class _LiquidCardState extends State<LiquidCard> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.period)..value = 0.0;

  @override
  void initState() {
    super.initState();
    if (LiquidMotion.enabled) _c.repeat();
  }
  final _LiquidShape _shape = _LiquidShape();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final br = BorderRadius.circular(widget.radius);
    return Padding(
      padding: const EdgeInsets.all(7),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _LiquidPainter(
                  repaint: _c,
                  shape: _shape,
                  anim: _c,
                  dark: dark,
                  radius: widget.radius,
                  amp: widget.amplitude,
                  seed: widget.seed,
                  beads: widget.beads,
                  rimBoost: 1,
                ),
              ),
            ),
          ),
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: br,
              onTap: widget.onTap,
              child: Padding(padding: widget.padding, child: widget.child),
            ),
          ),
        ],
      ),
    );
  }
}

/// A small rippling glass bubble (used behind the active navigation item).
class LiquidBubble extends StatefulWidget {
  const LiquidBubble({super.key, this.size = 62, this.child});
  final double size;
  final Widget? child;
  @override
  State<LiquidBubble> createState() => _LiquidBubbleState();
}

class _LiquidBubbleState extends State<LiquidBubble> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 5));

  @override
  void initState() {
    super.initState();
    if (LiquidMotion.enabled) _c.repeat();
  }
  final _LiquidShape _shape = _LiquidShape();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _LiquidPainter(
                repaint: _c,
                shape: _shape,
                anim: _c,
                dark: dark,
                radius: widget.size / 2,
                amp: 1.8,
                seed: 1.3,
                beads: const [0.62],
                rimBoost: 1.3,
              ),
            ),
          ),
          if (widget.child != null) widget.child!,
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Glass primitives
// ─────────────────────────────────────────────────────────────────────────

BoxDecoration glassDecoration(BuildContext context, {double radius = 24, bool glow = false, bool strong = false}) {
  final sem = context.sem;
  final dark = Theme.of(context).brightness == Brightness.dark;
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: dark
          ? [Colors.white.withValues(alpha: strong ? 0.22 : 0.15), Colors.white.withValues(alpha: strong ? 0.08 : 0.05)]
          : [Colors.white.withValues(alpha: strong ? 0.9 : 0.72), Colors.white.withValues(alpha: strong ? 0.55 : 0.4)],
    ),
    border: Border.all(
      color: glow ? Tk.accent.withValues(alpha: 0.9) : sem.glassRim.withValues(alpha: dark ? 0.5 : 0.95),
      width: glow ? 1.6 : 1.2,
    ),
    boxShadow: [BoxShadow(color: sem.glassShade, blurRadius: 18, offset: const Offset(0, 8))],
  );
}

/// Near-opaque frosted colour for sheets and dialogs.
Color sheetColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark ? const Color(0xF2141C27) : const Color(0xF2F2F6FA);

/// Glass card: translucent gradient body, bright rim, soft shadow.
/// Set [blur] for surfaces that float over scrolling content (bars, sheets).
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.onTap,
    this.glow = false,
    this.padding = const EdgeInsets.all(Tk.s16),
    this.radius = 24,
    this.blur = false,
  });
  final Widget child;
  final VoidCallback? onTap;
  final bool glow;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool blur;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(radius);
    final inner = Material(
      type: MaterialType.transparency,
      child: InkWell(borderRadius: br, onTap: onTap, child: Padding(padding: padding, child: child)),
    );
    final deco = glassDecoration(context, radius: radius, glow: glow);
    if (!blur) return DecoratedBox(decoration: deco, child: inner);
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: br, boxShadow: deco.boxShadow),
      child: ClipRRect(
        borderRadius: br,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: DecoratedBox(decoration: deco.copyWith(boxShadow: const []), child: inner),
        ),
      ),
    );
  }
}

/// Small caption shown above card titles.
class CardEyebrow extends StatelessWidget {
  const CardEyebrow(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Text(
        text,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Theme.of(context).extension<SemanticColors>()!.mutedText,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
      );
}

/// Glass slider-style progress bar: inset groove, silver fill, glass knob.
class GlowBar extends StatelessWidget {
  const GlowBar({super.key, required this.value, this.color, this.height = 14, this.ticks = false});
  final double value; // 0..1 filled
  final Color? color;
  final double height;
  final bool ticks;

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    final sem = context.sem;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final knob = height >= 10;
    final knobD = height + 12;
    final total = knob ? knobD : height;
    final fillColors = color != null
        ? [color!.withValues(alpha: 0.95), color!.withValues(alpha: 0.65)]
        : (dark
            ? [Colors.white.withValues(alpha: 0.95), Colors.white.withValues(alpha: 0.5)]
            : const [Color(0xFF3B4A5C), Color(0xFF7A8BA0)]);
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth.isFinite ? c.maxWidth : 200.0;
        final usable = knob ? w - knobD : w;
        final fillW = knob ? knobD / 2 + v * usable : math.max(v * w, v > 0 ? height : 0.0);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: total,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: Center(
                      child: Container(
                        height: height,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(height),
                          color: dark ? Colors.black.withValues(alpha: 0.28) : const Color(0x338A9DB3),
                          border: Border.all(color: sem.glassRim.withValues(alpha: 0.45)),
                        ),
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    start: 0,
                    top: (total - height) / 2,
                    width: fillW,
                    height: height,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(height),
                        gradient: LinearGradient(colors: fillColors),
                      ),
                    ),
                  ),
                  if (knob)
                    PositionedDirectional(
                      start: v * usable,
                      top: 0,
                      child: Container(
                        width: knobD,
                        height: knobD,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: dark ? [Colors.white.withValues(alpha: 0.55), Colors.white.withValues(alpha: 0.18)] : [Colors.white, const Color(0xFFD3DCE6)],
                          ),
                          border: Border.all(color: Colors.white.withValues(alpha: dark ? 0.85 : 1), width: 1.6),
                          boxShadow: [BoxShadow(color: sem.glassShade, blurRadius: 8, offset: const Offset(0, 3))],
                        ),
                        child: Center(
                          child: Container(
                            width: knobD * 0.28,
                            height: knobD * 0.28,
                            decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: dark ? 0.9 : 0.8)),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (ticks) ...[
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < 32; i++)
                    Container(width: 1.2, height: i % 4 == 0 ? 9 : 6, color: sem.mutedText.withValues(alpha: 0.45)),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Round icon holder: glass disc with a solid icon colour.
class IconOrb extends StatelessWidget {
  const IconOrb({super.key, required this.icon, this.size = 48, this.color});
  final IconData icon;
  final double size;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final c = readableOn(context, color ?? Tk.accent);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark ? [Colors.white.withValues(alpha: 0.2), Colors.white.withValues(alpha: 0.05)] : [Colors.white, Colors.white.withValues(alpha: 0.45)],
        ),
        border: Border.all(color: context.sem.glassRim.withValues(alpha: dark ? 0.5 : 1), width: 1.1),
      ),
      child: Icon(icon, size: size * 0.5, color: c),
    );
  }
}

/// Small informational glass chip (status line, figures).
class GlassChip extends StatelessWidget {
  const GlassChip({super.key, required this.label, this.icon, this.color});
  final String label;
  final IconData? icon;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final c = color ?? Theme.of(context).colorScheme.onSurface;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark ? [Colors.white.withValues(alpha: 0.16), Colors.white.withValues(alpha: 0.05)] : [Colors.white.withValues(alpha: 0.9), Colors.white.withValues(alpha: 0.5)],
        ),
        border: Border.all(color: context.sem.glassRim.withValues(alpha: dark ? 0.5 : 1), width: 1.1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 16, color: color ?? context.sem.accentText), const SizedBox(width: 6)],
          Flexible(
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: c, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

/// Pill chip: glass when idle, solid gold when [filled].
class GlassPill extends StatelessWidget {
  const GlassPill({super.key, required this.label, this.icon, this.onTap, this.filled = false});
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool filled;
  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final fg = filled ? Tk.onAccent : Theme.of(context).colorScheme.onSurface;
    final r = BorderRadius.circular(40);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      borderRadius: r,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: r,
          gradient: filled
              ? const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Tk.goldSoft, Tk.accent])
              : LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: dark ? [Colors.white.withValues(alpha: 0.2), Colors.white.withValues(alpha: 0.06)] : [Colors.white.withValues(alpha: 0.9), Colors.white.withValues(alpha: 0.5)],
                ),
          border: Border.all(color: filled ? Colors.white.withValues(alpha: 0.7) : context.sem.glassRim.withValues(alpha: dark ? 0.55 : 1), width: 1.1),
          boxShadow: [BoxShadow(color: context.sem.glassShade, blurRadius: 12, offset: const Offset(0, 5))],
        ),
        child: InkWell(
          borderRadius: r,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Center(
                widthFactor: 1,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[Icon(icon, size: 18, color: fg), const SizedBox(width: 6)],
                    Flexible(
                      child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.labelLarge?.copyWith(color: fg, fontWeight: FontWeight.w700, height: 1.3)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Design-only copy for the new home / onboarding layout (ar / en).
class DS {
  DS._(this.ar);
  final bool ar;
  factory DS.of(BuildContext context) => DS._(Localizations.localeOf(context).languageCode == 'ar');

  String get smartBudget => ar ? 'الميزانية الذكية' : 'Smart budget';
  String get hello => ar ? 'أهلاً' : 'Hello';
  String get guest => ar ? 'صديقي' : 'friend';
  String get remainingOf => ar ? 'من' : 'of';
  String get leftPct => ar ? 'متبقي' : 'left';
  String get expenses => ar ? 'المصروفات' : 'Spent';
  String get savings => ar ? 'المتبقي' : 'Left';
  String get addExpense => ar ? 'إضافة مصروف' : 'Add expense';
  String get stockEyebrow => ar ? 'المخزون المنزلي' : 'Home inventory';
  String get alertsTitle => ar ? 'تنبيهات المخزون' : 'Stock alerts';
  String get allGood => ar ? 'كل شيء بخير' : 'All stocked up';
  String get allGoodSub => ar ? 'لا توجد نواقص أو منتجات قاربت على الانتهاء' : 'Nothing is low or expiring soon';
  String get mealsEyebrow => ar ? 'اقتراحات الوجبات اليومية' : 'Daily meal ideas';
  String get mealsTitle => ar ? 'وجبات اليوم' : "Today's meals";
  String get noMealsToday => ar ? 'لم تُحدد وجبات اليوم بعد' : 'No meals planned yet';
  String get chefEyebrow => ar ? 'الطاهي الذكي' : 'Smart chef';
  String get chefTitle => ar ? 'ماذا أطبخ الليلة؟' : 'What should I cook tonight?';
  String get chefSub => ar
      ? 'نقترح عليك وصفات من مخزونك الحالي وبما يناسب ميزانيتك وأفراد أسرتك، في ثوانٍ.'
      : 'Recipes picked from what you already have, fitted to your budget and household, in seconds.';
  String get chefCta => ar ? 'اكتشف وصفات اليوم' : "Discover tonight's recipes";
  String get chipStock => ar ? 'من مخزونك' : 'From your stock';
  String get chipBudget => ar ? 'على قدّ ميزانيتك' : 'Within budget';
  String get chipFamily => ar ? 'تناسب أسرتك' : 'Family-sized';
  String get weekEyebrow => ar ? 'آخر ٧ أيام' : 'Last 7 days';
  String get weekTitle => ar ? 'حركة المصروفات' : 'Spending trend';
  String get planTitle => ar ? 'التخطيط والوجبات' : 'Planning & meals';
  String get shortcuts => ar ? 'اختصارات سريعة' : 'Quick shortcuts';

  // Home (liquid glass)
  String get foodBudgetTitle => ar ? 'ميزانية الأكل الحالية' : 'Current food budget';
  String get consumed => ar ? 'مستهلك' : 'used';
  String get remainingWord => ar ? 'باقي' : 'Left';
  String get dayWord => ar ? 'يوم' : 'days';
  String get statusLabel => ar ? 'الوضع' : 'Status';
  String get statusGood => ar ? 'ممتاز وآمن' : 'Great and safe';
  String get dailySpend => ar ? 'المصروف اليومي' : 'Daily spend';
  String get aiMealsTitle => ar ? 'توليد الوجبات بالذكاء الاصطناعي' : 'AI meal generator';
  String get generateNow => ar ? 'توليد وجبة اقتصادية الآن' : 'Generate a budget meal now';
  String get stockAndShopping => ar ? 'المخزون والمشتريات' : 'Stock & shopping';
  String get shortagesTitle => ar ? 'نواقص المخزون' : 'Stock shortages';
  String get kitchenStock => ar ? 'مخزون المطبخ' : 'Kitchen stock';
  String get itemsWord => ar ? 'مواد' : 'items';
  String get noShortages => ar ? 'لا توجد نواقص' : 'Nothing missing';
  String get todaySuggestion => ar ? 'وجبات اليوم المقترحة' : "Today's meals";
  String get cost => ar ? 'التكلفة' : 'Cost';
  String get ready => ar ? 'صحة المخزون' : 'Stock health';
  String get kitchenItems => ar ? 'صنف في المطبخ' : 'items in your kitchen';

  // Onboarding
  String get nameTitle => ar ? 'أهلاً بك في توفيري' : 'Welcome to Tawfeeri';
  String get nameDesc => ar ? 'عرّفنا باسمك لنجعل التجربة أقرب إليك.' : 'Tell us your name so we can make it yours.';
  String get nameLabel => ar ? 'اسمك' : 'Your name';
  String get nameHint => ar ? 'مثال: سارة' : 'e.g. Sara';
  String get nameSkipNote => ar ? 'يمكنك تغييره لاحقاً' : 'You can change it later';

  // Shared / forms
  String get quickPick => ar ? 'اختيار سريع' : 'Quick pick';
  String get today => ar ? 'اليوم' : 'Today';
  String get in3d => ar ? 'بعد ٣ أيام' : 'In 3 days';
  String get in1w => ar ? 'بعد أسبوع' : 'In 1 week';
  String get in1m => ar ? 'بعد شهر' : 'In 1 month';
  String get in6m => ar ? 'بعد ٦ أشهر' : 'In 6 months';
  String get clearDate => ar ? 'مسح التاريخ' : 'Clear date';
  String get basics => ar ? 'الأساسيات' : 'Basics';
  String get pricing => ar ? 'التسعير' : 'Pricing';
  String get dates => ar ? 'التواريخ' : 'Dates';
  String get stockAlert => ar ? 'تنبيه المخزون' : 'Stock alert';
  String get lowAtHint => ar ? 'نبّهني عندما تصل الكمية إلى' : 'Alert me when quantity reaches';
  String get moreDetails => ar ? 'تفاصيل إضافية' : 'More details';
  String get mealDay => ar ? 'يوم الوجبة' : 'Meal day';
  String get servingsLabel => ar ? 'عدد الحصص' : 'Servings';
  String get fromRecipes => ar ? 'اختر من وصفاتك' : 'Pick from your recipes';
  String get dishName => ar ? 'اسم الوجبة' : 'Meal name';
  String get mealType => ar ? 'نوع الوجبة' : 'Meal type';
  String get difficulty => ar ? 'الصعوبة' : 'Difficulty';
  String get cuisine => ar ? 'المطبخ' : 'Cuisine';
  String get prepMin => ar ? 'دقائق التحضير' : 'Prep minutes';
  String get cookMin => ar ? 'دقائق الطهي' : 'Cook minutes';
  String get addIngredient => ar ? 'إضافة مكوّن' : 'Add ingredient';
  String get addStep => ar ? 'إضافة خطوة' : 'Add step';
  String get ingredientName => ar ? 'اسم المكوّن' : 'Ingredient';
  String get stepText => ar ? 'نص الخطوة' : 'Step';
  String get description => ar ? 'وصف مختصر' : 'Short description';
  String get contactDelivery => ar ? 'التواصل والتوصيل' : 'Contact & delivery';
  String get newExpense => ar ? 'مصروف جديد' : 'New expense';
  String get editExpenseT => ar ? 'تعديل المصروف' : 'Edit expense';
  String get amountQuick => ar ? 'مبالغ سريعة' : 'Quick amounts';
  String get budgetPeriod => ar ? 'فترة الميزانية' : 'Budget period';
  String get priceTitle => ar ? 'تعديل السعر' : 'Edit price';
  String get add2 => ar ? 'إضافة' : 'Add';
  String get nothingFound => ar ? 'لا توجد نتائج' : 'Nothing found';
  String get itemsInList => ar ? 'عناصر' : 'items';

  // Settings hub
  String get navSettings => ar ? 'الإعدادات' : 'Settings';
  String get settingsSub => ar ? 'تحكّم كامل في حسابك وبرنامجك' : 'Full control of your account and app';
  String get profile => ar ? 'الملف الشخصي' : 'Profile';
  String get yourName => ar ? 'اسمك' : 'Your name';
  String get editName => ar ? 'تعديل الاسم' : 'Edit name';
  String get setName => ar ? 'أضف اسمك' : 'Add your name';
  String get nameSaved => ar ? 'تم تحديث الاسم' : 'Name updated';
  String get management => ar ? 'الإدارة' : 'Management';
  String get customization => ar ? 'التخصيص' : 'Customization';
  String get appearance => ar ? 'المظهر' : 'Appearance';
  String get notifSection => ar ? 'الإشعارات' : 'Notifications';
  String get notifCenter => ar ? 'مركز الإشعارات' : 'Notification center';
  String get dataSection => ar ? 'البيانات والنسخ الاحتياطي' : 'Data & backup';
  String get aboutSection => ar ? 'عن التطبيق' : 'About';
  String get quickTools => ar ? 'أدوات سريعة' : 'Quick tools';
  String get householdSub => ar ? 'أفراد الأسرة والحصص والحساسية' : 'Members, portions and allergies';
  String get budgetSub => ar ? 'الميزانية والمصروفات والتحليلات' : 'Budget, expenses and analytics';
  String get storesSub => ar ? 'محلاتك المفضلة وأسعارها' : 'Your stores and their prices';
  String get productsSub => ar ? 'دليل المنتجات والأسعار التقديرية' : 'Product guide and estimated prices';
  String get recipesSub => ar ? 'مكتبة وصفاتك وإضافة وصفات جديدة' : 'Your recipe library';
  String get cookSub => ar ? 'وصفات من مخزونك الحالي' : 'Recipes from your stock';
  String get scanSub => ar ? 'اقرأ الفاتورة وسجّلها كمصروف' : 'Read an invoice and log it';
  String get backupSub => ar ? 'احفظ بياناتك أو استرجعها' : 'Save or restore your data';
}

// ─────────────────────────────────────────────────────────────────────────
// Shared page chrome, skeleton loaders and list widgets
// ─────────────────────────────────────────────────────────────────────────

/// Fade + slide-up entrance, staggered with [delayMs].
class Reveal extends StatefulWidget {
  const Reveal({super.key, required this.child, this.delayMs = 0});
  final Widget child;
  final int delayMs;
  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 560));
  late final Animation<double> _a = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    if (widget.delayMs <= 0) {
      _c.forward();
    } else {
      Future.delayed(Duration(milliseconds: widget.delayMs), () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _a,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, 0.07), end: Offset.zero).animate(_a),
          child: widget.child,
        ),
      );
}

/// Wraps skeleton boxes and gently pulses their opacity (flat, no gradient).
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});
  final Widget child;
  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: Tween<double>(begin: 0.45, end: 1).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
        child: widget.child,
      );
}

class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, this.width, this.height = 14, this.radius = 10});
  final double? width;
  final double height;
  final double radius;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(color: context.sem.raised, borderRadius: BorderRadius.circular(radius)),
    );
  }
}

/// A card-shaped placeholder with a leading orb and two text lines.
class SkeletonCard extends StatelessWidget {
  const SkeletonCard({super.key, this.height = 78, this.leading = true});
  final double height;
  final bool leading;
  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: 22,
      padding: const EdgeInsets.all(14),
      child: SizedBox(
        height: height - 28,
        child: Row(
          children: [
            if (leading) ...[const SkeletonBox(width: 46, height: 46, radius: 16), const SizedBox(width: 12)],
            const Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(height: 14, width: 150),
                  SizedBox(height: 10),
                  SkeletonBox(height: 10, width: 90),
                ],
              ),
            ),
            const SkeletonBox(width: 44, height: 22, radius: 8),
          ],
        ),
      ),
    );
  }
}

/// Full-page loading placeholder.
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.count = 5, this.itemHeight = 78, this.padding = const EdgeInsets.all(Tk.s16)});
  final int count;
  final double itemHeight;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: padding,
        itemCount: count,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, __) => SkeletonCard(height: itemHeight),
      ),
    );
  }
}

/// Inline block placeholder (cards, charts) with shimmer.
class SkeletonBlock extends StatelessWidget {
  const SkeletonBlock({super.key, this.height = 120, this.glow = false});
  final double height;
  final bool glow;
  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: GlassCard(
        glow: glow,
        child: SizedBox(
          height: height,
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: 90, height: 10),
              SizedBox(height: 14),
              SkeletonBox(width: 180, height: 22),
              SizedBox(height: 14),
              SkeletonBox(height: 12),
              Spacer(),
              SkeletonBox(width: 120, height: 34, radius: 20),
            ],
          ),
        ),
      ),
    );
  }
}

/// Standard page with the flat backdrop and a custom top bar.
class GlassPage extends StatelessWidget {
  const GlassPage({
    super.key,
    required this.title,
    required this.body,
    this.subtitle,
    this.actions = const [],
    this.fab,
    this.header,
  });
  final String title;
  final String? subtitle;
  final Widget body;
  final List<Widget> actions;
  final Widget? fab;
  final Widget? header; // optional widget under the title (filters, tabs)

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final sem = Theme.of(context).extension<SemanticColors>()!;
    final canBack = Navigator.of(context).canPop();
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: fab,
      body: AppBackdrop(
        // Bottom inset is kept so content never hides behind the system
        // gesture bar; inside the tab shell the nav bar already removes it.
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(Tk.s16, Tk.s12, Tk.s16, Tk.s12),
                child: Row(
                  children: [
                    if (canBack) ...[
                      _BarButton(icon: Icons.arrow_back_ios_new_rounded, onTap: () => Navigator.of(context).maybePop()),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w800, fontSize: 22, height: 1.3)),
                          ),
                          if (subtitle != null)
                            Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.bodySmall?.copyWith(color: sem.mutedText)),
                        ],
                      ),
                    ),
                    ...actions.expand((a) => [const SizedBox(width: 8), a]),
                  ],
                ),
              ),
              if (header != null) header!,
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }
}

class _BarButton extends StatelessWidget {
  const _BarButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return _GlassRoundButton(onTap: onTap, child: Icon(icon, size: 20));
  }
}

/// 48dp glass disc used for every round bar button.
class _GlassRoundButton extends StatelessWidget {
  const _GlassRoundButton({required this.child, required this.onTap});
  final Widget child;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark ? [Colors.white.withValues(alpha: 0.2), Colors.white.withValues(alpha: 0.06)] : [Colors.white.withValues(alpha: 0.95), Colors.white.withValues(alpha: 0.5)],
        ),
        border: Border.all(color: context.sem.glassRim.withValues(alpha: dark ? 0.55 : 1), width: 1.2),
        boxShadow: [BoxShadow(color: context.sem.glassShade, blurRadius: 12, offset: const Offset(0, 5))],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(width: 48, height: 48, child: Center(child: child)),
        ),
      ),
    );
  }
}

/// Round icon button for page-bar actions.
class BarAction extends StatelessWidget {
  const BarAction({super.key, required this.icon, required this.onTap, this.tooltip, this.color});
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip ?? '',
      child: _GlassRoundButton(onTap: onTap, child: Icon(icon, size: 22, color: color)),
    );
  }
}

/// Flat "add" button used on every list screen.
class GlowFab extends StatelessWidget {
  const GlowFab({super.key, required this.label, required this.onPressed, this.icon = Icons.add_rounded});
  final String label;
  final VoidCallback onPressed;
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Tk.goldSoft, Tk.accent]),
        border: Border.all(color: Colors.white.withValues(alpha: 0.75), width: 1.3),
        boxShadow: [BoxShadow(color: Tk.accent.withValues(alpha: 0.35), blurRadius: 22, offset: const Offset(0, 8))],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 24, color: Tk.onAccent),
                const SizedBox(width: 8),
                Text(label, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Tk.onAccent)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Row card used by every list (inventory, stores, products, ...).
class GlassTile extends StatelessWidget {
  const GlassTile({
    super.key,
    required this.title,
    this.subtitle,
    this.extra,
    this.leading,
    this.trailing,
    this.onTap,
    this.accent,
  });
  final String title;
  final String? subtitle;
  final Widget? extra;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final sem = Theme.of(context).extension<SemanticColors>()!;
    return GlassCard(
      radius: 22,
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 12)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800, fontSize: 15.5, height: 1.35)),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis, style: tt.bodySmall?.copyWith(color: sem.mutedText, fontSize: 13, height: 1.4)),
                ],
                if (extra != null) ...[const SizedBox(height: 6), extra!],
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
  }
}

/// Small round icon button for tile actions (delete, +, -).
class MiniAction extends StatelessWidget {
  const MiniAction({super.key, required this.icon, required this.onTap, this.color, this.tooltip});
  final IconData icon;
  final VoidCallback onTap;
  final Color? color;
  final String? tooltip;
  @override
  Widget build(BuildContext context) {
    final c = readableOn(context, color ?? Theme.of(context).extension<SemanticColors>()!.mutedText);
    return Tooltip(
      message: tooltip ?? '',
      child: InkResponse(
        onTap: onTap,
        radius: 26,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Center(child: Icon(icon, size: 22, color: c)),
        ),
      ),
    );
  }
}

/// Status chip ("low stock", "expired", ...): outline and text share one solid colour.
class StatusTag extends StatelessWidget {
  const StatusTag({super.key, required this.label, required this.color});
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final c = readableOn(context, color);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: c.withValues(alpha: 0.12),
        border: Border.all(color: c.withValues(alpha: 0.85), width: 1.2),
      ),
      child: Text(label, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: c, fontWeight: FontWeight.w800)),
    );
  }
}

/// Pill-style segmented control replacing SegmentedButton.
class GlassSegments<T> extends StatelessWidget {
  const GlassSegments({super.key, required this.items, required this.value, required this.onChanged});
  final List<({T value, String label})> items;
  final T value;
  final ValueChanged<T> onChanged;
  @override
  Widget build(BuildContext context) {
    final sem = Theme.of(context).extension<SemanticColors>()!;
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: glassDecoration(context, radius: 24),
      child: Row(
        children: items.map((it) {
          final sel = it.value == value;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(it.value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                padding: const EdgeInsets.symmetric(vertical: 13),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: sel ? const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Tk.goldSoft, Tk.accent]) : null,
                  border: sel ? Border.all(color: Colors.white.withValues(alpha: 0.7)) : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  it.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: sel ? Tk.onAccent : sem.mutedText,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Search field in the glass style.
class GlassSearch extends StatelessWidget {
  const GlassSearch({super.key, required this.hint, required this.onChanged});
  final String hint;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(Icons.search_rounded, color: context.sem.accentText),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }
}

/// Centered empty-state with an icon disc and an optional action.
class GlassEmpty extends StatelessWidget {
  const GlassEmpty({super.key, required this.icon, required this.message, this.actionLabel, this.onAction});
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final sem = Theme.of(context).extension<SemanticColors>()!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Tk.s24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconOrb(icon: icon, size: 92),
            const SizedBox(height: Tk.s12),
            Text(message, textAlign: TextAlign.center, style: tt.bodyLarge?.copyWith(color: sem.mutedText, height: 1.5, fontWeight: FontWeight.w600)),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: Tk.s12),
              GlassPill(label: actionLabel!, icon: Icons.add_rounded, filled: true, onTap: onAction),
            ],
          ],
        ),
      ),
    );
  }
}

/// Section heading with an optional trailing action.
class GlassSection extends StatelessWidget {
  const GlassSection(this.title, {super.key, this.padding = const EdgeInsets.fromLTRB(4, 8, 4, 8)});
  final String title;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => Padding(
        padding: padding,
        child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900, fontSize: 18)),
      );
}


/// Marker for widgets that [bentoRows] may pack two per row.
mixin BentoCell on Widget {}

/// Square-ish bento tile for two-column layouts. Takes the same parameters as
/// [GlassTile]; the icon sits on top, the text below, actions at the end.
class BentoTile extends StatelessWidget with BentoCell {
  const BentoTile({
    super.key,
    required this.title,
    this.subtitle,
    this.extra,
    this.leading,
    this.trailing,
    this.onTap,
    this.trailingTop = false,
  });
  final String title;
  final String? subtitle;
  final Widget? extra;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool trailingTop; // put [trailing] beside the icon instead of at the bottom

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final sem = Theme.of(context).extension<SemanticColors>()!;
    final top = leading != null || (trailingTop && trailing != null);
    return GlassCard(
      radius: 22,
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (top) ...[
            Row(children: [if (leading != null) leading!, const Spacer(), if (trailingTop && trailing != null) trailing!]),
            const SizedBox(height: 10),
          ],
          Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
          if (subtitle != null) ...[
            const SizedBox(height: 3),
            Text(subtitle!, maxLines: 3, overflow: TextOverflow.ellipsis, style: tt.bodySmall?.copyWith(color: sem.mutedText)),
          ],
          if (extra != null) ...[const SizedBox(height: 8), extra!],
          if (!trailingTop && trailing != null)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerEnd, child: trailing!),
            ),
        ],
      ),
    );
  }
}

/// Packs consecutive [BentoTile]s two per row; any other widget keeps the full width.
List<Widget> bentoRows(List<Widget> kids, {double gap = 10, int columns = 2}) {
  final out = <Widget>[];
  final buf = <Widget>[];
  void flush() {
    for (var i = 0; i < buf.length; i += 2) {
      if (columns < 2 || i + 1 >= buf.length) {
        if (columns < 2 && i + 1 < buf.length) {
          // Very narrow screen: every tile gets its own row.
          out.add(Padding(padding: EdgeInsets.only(bottom: gap), child: buf[i]));
          out.add(Padding(padding: EdgeInsets.only(bottom: gap), child: buf[i + 1]));
          continue;
        }
        // An odd last tile takes the full width instead of leaving a hole.
        out.add(Padding(padding: EdgeInsets.only(bottom: gap), child: buf[i]));
        continue;
      }
      final b = buf[i + 1];
      out.add(Padding(
        padding: EdgeInsets.only(bottom: gap),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [Expanded(child: buf[i]), SizedBox(width: gap), Expanded(child: b)],
          ),
        ),
      ));
    }
    buf.clear();
  }

  for (final k in kids) {
    if (k is BentoCell) {
      buf.add(k);
    } else {
      flush();
      out.add(k);
    }
  }
  flush();
  return out;
}

/// Scrolling page body that lays [BentoTile]s out as a two-column bento grid.
Widget bentoList({required EdgeInsetsGeometry padding, required List<Widget> children}) {
  // Extra room at the end so the floating add button never covers the last row.
  return LayoutBuilder(
    builder: (context, c) {
      final cells = bentoRows(children, columns: c.maxWidth < 340 ? 1 : 2);
      return ListView.builder(
        padding: padding.add(const EdgeInsets.only(bottom: 96)),
        itemCount: cells.length,
        itemBuilder: (_, i) => cells[i],
      );
    },
  );
}
