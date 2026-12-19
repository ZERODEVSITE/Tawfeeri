import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:tawfeeri/app_theme.dart';
import 'package:tawfeeri/tokens.dart';

/// Visual building blocks for the TAWFEERI "Liquid Glass + Water" design.
/// Design only: no data or business logic lives here.
///
/// Every surface is drawn as a thick, refractive drop of water:
///  * a bright, doubled rim with a faint chromatic fringe,
///  * a wide inner glow (the bulge of the water),
///  * a dark inner shade along the bottom and a caustic glint at the opposite corner,
///  * a glossy streak, and
///  * droplets that cling to the rim and drip off the hero cards.

const Color _w0 = Color(0x00FFFFFF);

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
    // Soft light pools so the glass always has something to refract.
    void pool(Offset c, double r, Color col) {
      canvas.drawCircle(
        c,
        r,
        Paint()..shader = RadialGradient(colors: [col, col.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    pool(Offset(size.width * 0.88, size.height * 0.10), size.width * 0.95, dark ? const Color(0x3A6F93BD) : const Color(0xB3FFFFFF));
    pool(Offset(size.width * 0.04, size.height * 0.46), size.width * 0.75, dark ? const Color(0x1F4B77A8) : const Color(0x66B7CBE0));
    pool(Offset(size.width * 0.12, size.height * 0.86), size.width * 0.95, dark ? const Color(0x2A3D6A99) : const Color(0x80A9BBCE));
    pool(Offset(size.width * 0.95, size.height * 0.72), size.width * 0.6, dark ? const Color(0x14F2B84B) : const Color(0x33F2B84B));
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
// The water-glass look, shared by every surface
// ─────────────────────────────────────────────────────────────────────────

/// Global switch for the looping water animations (widget tests turn it off
/// so `pumpAndSettle` can finish).
class LiquidMotion {
  LiquidMotion._();
  static bool enabled = true;
}

/// Paints a thick, refractive drop of water inside [path].
///
/// [radius] is the corner radius of the underlying shape (used for the inset
/// hairline and the gloss streak). [tint] recolours the rim (gold for focus).
void paintWaterGlass(
  Canvas canvas,
  Path path,
  Rect rect, {
  required bool dark,
  required double radius,
  double rim = 1,
  bool shadow = true,
  bool body = true,
  Color? tint,
}) {
  final w = rect.width, h = rect.height;
  final small = h < 90 || w < 90;
  final white = tint ?? Colors.white;

  if (shadow) {
    canvas.drawPath(
      path.shift(Offset(0, small ? 5 : 12)),
      Paint()
        ..color = dark ? const Color(0x73000000) : const Color(0x3390A4BA)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, small ? 9 : 20),
    );
  }

  if (body) {
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [Color(0x47FFFFFF), Color(0x12CFE0FF), Color(0x2EFFFFFF)]
              : const [Color(0xCCFFFFFF), Color(0x73FFFFFF), Color(0xA8FFFFFF)],
          stops: const [0, 0.55, 1],
        ).createShader(rect),
    );
  }

  canvas.save();
  canvas.clipPath(path);

  // 1. The bulge: a wide soft glow hugging the inside of the rim.
  canvas.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = small ? 18 : 28
      ..color = Colors.white.withValues(alpha: (dark ? 0.22 : 0.6) * rim)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, small ? 8 : 13),
  );

  // 2. Water thickness: a dark inner shade along the bottom edge only.
  canvas.drawPath(
    path.shift(const Offset(0, -6)),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8)
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0x00000000),
          const Color(0x00000000),
          dark ? const Color(0x4D000000) : const Color(0x386E8299),
        ],
        stops: const [0, 0.62, 1],
      ).createShader(rect),
  );

  // 3. Caustic glint where light leaves the drop (bottom-right).
  canvas.drawPath(
    path.shift(const Offset(-2, -3)),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5)
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [_w0, _w0, Colors.white.withValues(alpha: (dark ? 0.62 : 0.85) * rim)],
        stops: const [0, 0.55, 1],
      ).createShader(rect),
  );

  // 4. Top sheen.
  final sheen = Rect.fromLTWH(0, 0, w, h * 0.5);
  canvas.drawRect(
    sheen,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.white.withValues(alpha: dark ? 0.15 : 0.5), _w0],
      ).createShader(sheen),
  );

  // 5. Glossy streak and its dot.
  final sw = math.min(w * 0.42, 190.0);
  final sx = math.max(radius * 0.55, 12.0);
  canvas.drawRRect(
    RRect.fromRectAndRadius(Rect.fromLTWH(sx, small ? 4 : 7, sw, small ? 3.2 : 4.6), const Radius.circular(3)),
    Paint()
      ..color = Colors.white.withValues(alpha: dark ? 0.62 : 0.95)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6),
  );
  canvas.drawCircle(
    Offset(sx + sw + 9, small ? 5.6 : 9.3),
    small ? 1.5 : 2.3,
    Paint()..color = Colors.white.withValues(alpha: dark ? 0.75 : 1),
  );

  // 6. Inset hairline: the inner wall of the glass.
  final inset = Path()..addRRect(RRect.fromRectAndRadius(rect.deflate(small ? 4.5 : 7), Radius.circular(math.max(2, radius - 7))));
  canvas.drawPath(
    inset,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: dark ? 0.55 : 0.95),
          _w0,
          _w0,
          Colors.white.withValues(alpha: dark ? 0.32 : 0.6),
        ],
        stops: const [0, 0.35, 0.7, 1],
      ).createShader(rect),
  );
  canvas.restore();

  // Rim: soft halo, chromatic fringe, then the sharp bright edge.
  canvas.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..color = white.withValues(alpha: (dark ? 0.12 : 0.32) * rim)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
  );
  if (tint == null) {
    canvas.drawPath(
      path.shift(const Offset(-0.9, 0)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0x5578D8FF),
    );
    canvas.drawPath(
      path.shift(const Offset(0.9, 0)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0x40FFB46B),
    );
  }
  canvas.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          white.withValues(alpha: dark ? 0.92 : 1.0),
          white.withValues(alpha: dark ? 0.2 : 0.55),
          white.withValues(alpha: dark ? 0.6 : 0.92),
        ],
        stops: const [0, 0.55, 1],
      ).createShader(rect),
  );
}

/// A droplet that hangs from [top], stretches by [len] and ends in a bulb.
void _paintDrip(Canvas canvas, Offset top, double len, double r, bool dark) {
  final cx = top.dx;
  final cy = top.dy + len;
  final p = Path()
    ..moveTo(cx - r * 0.45, top.dy - 3)
    ..cubicTo(cx - r * 0.35, top.dy + len * 0.45, cx - r, cy - r * 1.2, cx - r, cy)
    ..arcToPoint(Offset(cx + r, cy), radius: Radius.circular(r), clockwise: false)
    ..cubicTo(cx + r, cy - r * 1.2, cx + r * 0.35, top.dy + len * 0.45, cx + r * 0.45, top.dy - 3)
    ..close();
  canvas.drawPath(p, Paint()..color = Colors.white.withValues(alpha: dark ? 0.16 : 0.42));
  canvas.drawPath(
    p,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..color = Colors.white.withValues(alpha: dark ? 0.7 : 0.95),
  );
  canvas.drawCircle(Offset(cx - r * 0.35, cy - r * 0.3), r * 0.3, Paint()..color = Colors.white.withValues(alpha: 0.95));
}

/// A round bead of water with a specular dot.
void paintWaterBead(Canvas canvas, Offset c, double r, bool dark, {double alpha = 1}) {
  canvas.drawCircle(
    c,
    r,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.3, -0.35),
        colors: [
          Colors.white.withValues(alpha: (dark ? 0.06 : 0.22) * alpha),
          Colors.white.withValues(alpha: (dark ? 0.34 : 0.55) * alpha),
        ],
      ).createShader(Rect.fromCircle(center: c, radius: r)),
  );
  canvas.drawCircle(
    c,
    r,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: (dark ? 0.7 : 0.95) * alpha),
  );
  canvas.drawCircle(c.translate(-r * 0.35, -r * 0.35), r * 0.28, Paint()..color = Colors.white.withValues(alpha: 0.95 * alpha));
}

// ─────────────────────────────────────────────────────────────────────────
// Liquid shape: a rounded rectangle whose rim ripples like water
// ─────────────────────────────────────────────────────────────────────────

class _LiquidShape {
  Size _size = Size.zero;
  double _radius = -1;
  final List<Offset> _pts = [];
  final List<Offset> _nrm = [];
  List<Offset> last = const [];
  static const int n = 84;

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
    required this.jelly,
    required this.dark,
    required this.radius,
    required this.amp,
    required this.seed,
    required this.beads,
    required this.drips,
    required this.rimBoost,
    required this.shadow,
  }) : super(repaint: repaint);

  final _LiquidShape shape;
  final Animation<double> anim;
  final Animation<double>? jelly;
  final bool dark;
  final double radius, amp, seed;
  final List<double> beads;
  final List<double> drips;
  final double rimBoost;
  final bool shadow;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final j = (jelly?.value ?? 0).abs().clamp(0.0, 1.5);
    final path = shape.path(size, radius, anim.value, amp * (1 + 1.6 * j), seed);
    paintWaterGlass(canvas, path, rect, dark: dark, radius: radius, rim: rimBoost, shadow: shadow);

    // Droplets clinging to the rim.
    for (var k = 0; k < beads.length; k++) {
      final r = 3.0 + (k % 3) * 1.6;
      paintWaterBead(canvas, shape.bead(beads[k], r * 0.9), r, dark);
    }

    // Water that gathers on the bottom edge, stretches, and drops off.
    for (var i = 0; i < drips.length; i++) {
      final maxLen = 13.0 + (i % 3) * 5;
      final r = 3.4 + (i % 2) * 1.0;
      final x = size.width * drips[i];
      final p = (anim.value * 3 + i * 0.37 + seed * 0.11) % 1.0;
      const split = 0.72;
      if (p < split) {
        final k = Curves.easeInCubic.transform(p / split);
        _paintDrip(canvas, Offset(x, size.height - 1.5), 2 + maxLen * k, r * (0.55 + 0.45 * k), dark);
      } else {
        final k = (p - split) / (1 - split);
        final y = size.height + maxLen + 2 + 40 * k * k;
        paintWaterBead(canvas, Offset(x, y), r * (1 - 0.45 * k), dark, alpha: 1 - k);
      }
    }
  }

  @override
  bool shouldRepaint(_LiquidPainter old) => old.dark != dark || old.radius != radius || old.amp != amp || old.drips != drips || old.beads != beads;
}

/// A glass panel with a living, rippling water rim (the hero cards of the app).
/// Press it and it squashes like a drop of water, then wobbles back.
class LiquidCard extends StatefulWidget {
  const LiquidCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(22),
    this.radius = 34,
    this.amplitude = 3.6,
    this.seed = 0,
    this.beads = const [0.06, 0.41, 0.77],
    this.drips = const [],
    this.period = const Duration(seconds: 9),
    this.inset = 7,
    this.blur = false,
  });
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double radius, amplitude, seed, inset;
  final List<double> beads;

  /// Positions (0..1 along the bottom edge) of water drips.
  final List<double> drips;
  final Duration period;

  /// Frost whatever scrolls behind the card (floating bars).
  final bool blur;

  @override
  State<LiquidCard> createState() => _LiquidCardState();
}

class _LiquidCardState extends State<LiquidCard> with TickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.period)..value = 0.0;
  late final AnimationController _jelly = AnimationController.unbounded(vsync: this, value: 0);
  final _LiquidShape _shape = _LiquidShape();

  @override
  void initState() {
    super.initState();
    if (LiquidMotion.enabled) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    _jelly.dispose();
    super.dispose();
  }

  void _press(bool down) {
    if (!LiquidMotion.enabled || widget.onTap == null) return;
    if (down) {
      _jelly.animateTo(1, duration: const Duration(milliseconds: 110), curve: Curves.easeOut);
    } else {
      _jelly.animateWith(SpringSimulation(const SpringDescription(mass: 1, stiffness: 190, damping: 6.5), _jelly.value, 0, _jelly.velocity));
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final br = BorderRadius.circular(widget.radius);
    final painter = RepaintBoundary(
      child: CustomPaint(
        painter: _LiquidPainter(
          repaint: Listenable.merge([_c, _jelly]),
          shape: _shape,
          anim: _c,
          jelly: _jelly,
          dark: dark,
          radius: widget.radius,
          amp: widget.amplitude,
          seed: widget.seed,
          beads: widget.beads,
          drips: widget.drips,
          rimBoost: 1,
          shadow: true,
        ),
      ),
    );
    final stack = Stack(
      clipBehavior: Clip.none,
      children: [
        if (widget.blur)
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(math.max(4, widget.radius - 2)),
              child: BackdropFilter(filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16), child: const SizedBox.expand()),
            ),
          ),
        Positioned.fill(child: IgnorePointer(child: painter)),
        Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: br,
            onTap: widget.onTap,
            onHighlightChanged: _press,
            splashColor: Colors.white.withValues(alpha: dark ? 0.12 : 0.35),
            highlightColor: Colors.transparent,
            splashFactory: InkRipple.splashFactory,
            child: Padding(padding: widget.padding, child: widget.child),
          ),
        ),
      ],
    );
    return Padding(
      padding: EdgeInsets.all(widget.inset),
      child: AnimatedBuilder(
        animation: _jelly,
        builder: (_, child) {
          final j = _jelly.value;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.diagonal3Values(1 + 0.012 * j, 1 - 0.028 * j, 1),
            child: child,
          );
        },
        child: stack,
      ),
    );
  }
}

/// A small rippling glass bubble (used behind the active navigation item and
/// as the hero of onboarding pages).
class LiquidBubble extends StatefulWidget {
  const LiquidBubble({super.key, this.size = 62, this.child, this.amplitude = 2.0});
  final double size;
  final double amplitude;
  final Widget? child;
  @override
  State<LiquidBubble> createState() => _LiquidBubbleState();
}

class _LiquidBubbleState extends State<LiquidBubble> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 5));
  final _LiquidShape _shape = _LiquidShape();

  @override
  void initState() {
    super.initState();
    if (LiquidMotion.enabled) _c.repeat();
  }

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
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _LiquidPainter(
                  repaint: _c,
                  shape: _shape,
                  anim: _c,
                  jelly: null,
                  dark: dark,
                  radius: widget.size / 2,
                  amp: widget.amplitude,
                  seed: 1.3,
                  beads: const [0.62],
                  drips: const [],
                  rimBoost: 1.3,
                  shadow: true,
                ),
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
          ? [Colors.white.withValues(alpha: strong ? 0.26 : 0.18), Colors.white.withValues(alpha: strong ? 0.09 : 0.06)]
          : [Colors.white.withValues(alpha: strong ? 0.92 : 0.76), Colors.white.withValues(alpha: strong ? 0.58 : 0.44)],
    ),
    border: Border.all(
      color: glow ? Tk.accent.withValues(alpha: 0.9) : sem.glassRim.withValues(alpha: dark ? 0.55 : 0.95),
      width: glow ? 1.6 : 1.3,
    ),
    boxShadow: [BoxShadow(color: sem.glassShade, blurRadius: 18, offset: const Offset(0, 8))],
  );
}

/// Near-opaque frosted colour for sheets and dialogs.
Color sheetColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark ? const Color(0xF2141C27) : const Color(0xF2F2F6FA);

class _GlassPainter extends CustomPainter {
  _GlassPainter({required this.dark, required this.radius, required this.glow, required this.shadow});
  final bool dark, glow, shadow;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final r = math.min(radius, size.shortestSide / 2);
    final path = Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(r)));
    paintWaterGlass(canvas, path, rect, dark: dark, radius: r, shadow: shadow, tint: glow ? Tk.accent : null);
  }

  @override
  bool shouldRepaint(_GlassPainter old) => old.dark != dark || old.radius != radius || old.glow != glow || old.shadow != shadow;
}

/// Glass card: a 3D drop of glass with a bright refractive rim and soft shadow.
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
    final dark = Theme.of(context).brightness == Brightness.dark;
    final br = BorderRadius.circular(radius);
    final inner = Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: br,
        onTap: onTap,
        splashColor: Colors.white.withValues(alpha: dark ? 0.12 : 0.35),
        highlightColor: Colors.white.withValues(alpha: dark ? 0.04 : 0.12),
        splashFactory: InkRipple.splashFactory,
        child: Padding(padding: padding, child: child),
      ),
    );
    if (!blur) {
      return CustomPaint(
        painter: _GlassPainter(dark: dark, radius: radius, glow: glow, shadow: true),
        child: inner,
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: br,
        boxShadow: [BoxShadow(color: dark ? const Color(0x66000000) : const Color(0x3390A4BA), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: ClipRRect(
        borderRadius: br,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: CustomPaint(
            painter: _GlassPainter(dark: dark, radius: radius, glow: glow, shadow: false),
            child: inner,
          ),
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

// ─────────────────────────────────────────────────────────────────────────
// Water bar (slider-style progress) and water level
// ─────────────────────────────────────────────────────────────────────────

class _WaterFillPainter extends CustomPainter {
  _WaterFillPainter({required this.anim, required this.colors, required this.dark}) : super(repaint: anim);
  final Animation<double> anim;
  final List<Color> colors;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(size.height / 2));
    canvas.drawRRect(rr, Paint()..shader = LinearGradient(colors: colors).createShader(rect));
    canvas.save();
    canvas.clipRRect(rr);
    // Gloss on the upper half.
    final top = Rect.fromLTWH(0, 0, size.width, size.height * 0.52);
    canvas.drawRect(
      top,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white.withValues(alpha: 0.7), Colors.white.withValues(alpha: 0.05)],
        ).createShader(top),
    );
    // Dark belly.
    final bot = Rect.fromLTWH(0, size.height * 0.62, size.width, size.height * 0.38);
    canvas.drawRect(
      bot,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_w0, Colors.black.withValues(alpha: dark ? 0.22 : 0.14)],
        ).createShader(bot),
    );
    // A sheen that glides along the water.
    final bandW = math.max(28.0, size.width * 0.22);
    final x = (anim.value * 1.5 - 0.25) * (size.width + bandW) - bandW;
    final band = Rect.fromLTWH(x, 0, bandW, size.height);
    canvas.drawRect(
      band,
      Paint()
        ..shader = LinearGradient(colors: [_w0, Colors.white.withValues(alpha: 0.55), _w0]).createShader(band),
    );
    canvas.restore();
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: 0.6),
    );
  }

  @override
  bool shouldRepaint(_WaterFillPainter old) => old.dark != dark || old.colors != colors;
}

/// Glass slider-style progress bar: inset groove, water fill, glass knob.
class GlowBar extends StatefulWidget {
  const GlowBar({super.key, required this.value, this.color, this.height = 14, this.ticks = false});
  final double value; // 0..1 filled
  final Color? color;
  final double height;
  final bool ticks;

  @override
  State<GlowBar> createState() => _GlowBarState();
}

class _GlowBarState extends State<GlowBar> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200));

  @override
  void initState() {
    super.initState();
    if (LiquidMotion.enabled) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.value.clamp(0.0, 1.0);
    final height = widget.height;
    final sem = context.sem;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final knob = height >= 10;
    final knobD = height + 14;
    final total = knob ? knobD : height;
    final color = widget.color;
    final fillColors = color != null
        ? [color.withValues(alpha: 0.98), color.withValues(alpha: 0.7)]
        : (dark
            ? [Colors.white.withValues(alpha: 0.98), const Color(0xFFB6CBE3).withValues(alpha: 0.78)]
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
                  // Inset groove.
                  Positioned.fill(
                    child: Center(
                      child: Container(
                        height: height,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(height),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: dark
                                ? [Colors.black.withValues(alpha: 0.42), Colors.white.withValues(alpha: 0.06)]
                                : const [Color(0x558A9DB3), Color(0x1A8A9DB3)],
                          ),
                          border: Border.all(color: sem.glassRim.withValues(alpha: 0.5)),
                        ),
                      ),
                    ),
                  ),
                  if (fillW > 0)
                    PositionedDirectional(
                      start: 0,
                      top: (total - height) / 2,
                      width: fillW,
                      height: height,
                      child: RepaintBoundary(
                        child: CustomPaint(painter: _WaterFillPainter(anim: _c, colors: fillColors, dark: dark)),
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
                          gradient: RadialGradient(
                            center: const Alignment(-0.35, -0.4),
                            radius: 0.95,
                            colors: dark
                                ? [Colors.white.withValues(alpha: 0.85), Colors.white.withValues(alpha: 0.22)]
                                : const [Colors.white, Color(0xFFC6D2E0)],
                          ),
                          border: Border.all(color: Colors.white.withValues(alpha: dark ? 0.95 : 1), width: 1.6),
                          boxShadow: [
                            BoxShadow(color: sem.glassShade, blurRadius: 10, offset: const Offset(0, 4)),
                            BoxShadow(color: Colors.white.withValues(alpha: dark ? 0.25 : 0.5), blurRadius: 10),
                          ],
                        ),
                        child: Center(
                          child: Container(
                            width: knobD * 0.3,
                            height: knobD * 0.3,
                            decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: dark ? 0.95 : 0.85)),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (widget.ticks) ...[
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < 32; i++) Container(width: 1.2, height: i % 4 == 0 ? 9 : 6, color: sem.mutedText.withValues(alpha: 0.45)),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter({required this.anim, required this.level, required this.dark, required this.color}) : super(repaint: anim);
  final Animation<double> anim;
  final double level; // 0..1
  final bool dark;
  final Color color;

  Path _wave(Size size, double y0, double amp, double phase, double freq) {
    final p = Path()..moveTo(0, size.height);
    p.lineTo(0, y0);
    for (double x = 0; x <= size.width + 4; x += 4) {
      p.lineTo(x, y0 + math.sin(x / size.width * math.pi * freq + phase) * amp);
    }
    p.lineTo(size.width, size.height);
    p.close();
    return p;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || level <= 0) return;
    final y0 = size.height * (1 - level.clamp(0.0, 1.0));
    final ph = anim.value * math.pi * 2;
    final back = _wave(size, y0 - 2, 5, ph + 1.6, 3.2);
    final front = _wave(size, y0 + 1, 4, -ph, 2.4);
    final rect = Offset.zero & size;
    canvas.drawPath(
      back,
      Paint()..color = color.withValues(alpha: dark ? 0.16 : 0.2),
    );
    canvas.drawPath(
      front,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: dark ? 0.34 : 0.34), color.withValues(alpha: dark ? 0.1 : 0.12)],
        ).createShader(rect),
    );
    // Bright surface line.
    final line = Path();
    for (double x = 0; x <= size.width + 4; x += 4) {
      final y = y0 + 1 + math.sin(x / size.width * math.pi * 2.4 - ph) * 4;
      if (x == 0) {
        line.moveTo(x, y);
      } else {
        line.lineTo(x, y);
      }
    }
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: dark ? 0.75 : 0.95),
    );
    // A few bubbles rising through the water.
    for (var i = 0; i < 4; i++) {
      final k = (anim.value * 1.0 + i * 0.27) % 1.0;
      final x = size.width * (0.14 + i * 0.22) + math.sin(k * math.pi * 3 + i) * 5;
      final y = size.height - (size.height - y0) * k;
      canvas.drawCircle(
        Offset(x, y),
        1.6 + (i % 2) * 1.2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.white.withValues(alpha: 0.7 * (1 - k)),
      );
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.level != level || old.dark != dark || old.color != color;
}

/// A glass card whose lower part is filled with moving water up to [level].
class WaterLevelCard extends StatefulWidget {
  const WaterLevelCard({
    super.key,
    required this.level,
    required this.child,
    this.onTap,
    this.radius = 24,
    this.padding = const EdgeInsets.all(14),
    this.color,
  });
  final double level; // 0..1
  final Widget child;
  final VoidCallback? onTap;
  final double radius;
  final EdgeInsetsGeometry padding;
  final Color? color;

  @override
  State<WaterLevelCard> createState() => _WaterLevelCardState();
}

class _WaterLevelCardState extends State<WaterLevelCard> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 6));

  @override
  void initState() {
    super.initState();
    if (LiquidMotion.enabled) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final color = widget.color ?? (dark ? const Color(0xFF9CC4F0) : const Color(0xFF5E93C9));
    return GlassCard(
      radius: widget.radius,
      onTap: widget.onTap,
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(widget.radius - 1),
              child: RepaintBoundary(
                child: CustomPaint(painter: _WavePainter(anim: _c, level: widget.level, dark: dark, color: color)),
              ),
            ),
          ),
          Padding(padding: widget.padding, child: widget.child),
        ],
      ),
    );
  }
}

/// Round icon holder: a glass bead with a solid icon colour.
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
        gradient: RadialGradient(
          center: const Alignment(-0.4, -0.5),
          radius: 1.1,
          colors: dark ? [Colors.white.withValues(alpha: 0.34), Colors.white.withValues(alpha: 0.05)] : [Colors.white, Colors.white.withValues(alpha: 0.4)],
        ),
        border: Border.all(color: context.sem.glassRim.withValues(alpha: dark ? 0.7 : 1), width: 1.2),
        boxShadow: [
          BoxShadow(color: context.sem.glassShade, blurRadius: size * 0.24, offset: Offset(0, size * 0.08)),
          BoxShadow(color: c.withValues(alpha: dark ? 0.12 : 0.1), blurRadius: size * 0.3),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: size * 0.07,
            left: size * 0.2,
            right: size * 0.2,
            height: size * 0.26,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(size),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.white.withValues(alpha: dark ? 0.55 : 0.9), _w0],
                ),
              ),
            ),
          ),
          Icon(icon, size: size * 0.5, color: c),
        ],
      ),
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
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? [Colors.white.withValues(alpha: 0.26), Colors.white.withValues(alpha: 0.05)]
              : [Colors.white.withValues(alpha: 0.95), Colors.white.withValues(alpha: 0.5)],
        ),
        border: Border.all(color: context.sem.glassRim.withValues(alpha: dark ? 0.65 : 1), width: 1.2),
        boxShadow: [BoxShadow(color: context.sem.glassShade, blurRadius: 10, offset: const Offset(0, 4))],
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
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: dark ? [Colors.white.withValues(alpha: 0.28), Colors.white.withValues(alpha: 0.06)] : [Colors.white.withValues(alpha: 0.95), Colors.white.withValues(alpha: 0.5)],
                ),
          border: Border.all(color: filled ? Colors.white.withValues(alpha: 0.8) : context.sem.glassRim.withValues(alpha: dark ? 0.7 : 1), width: 1.2),
          boxShadow: [
            BoxShadow(color: filled ? Tk.accent.withValues(alpha: 0.35) : context.sem.glassShade, blurRadius: 14, offset: const Offset(0, 6)),
          ],
        ),
        child: InkWell(
          borderRadius: r,
          onTap: onTap,
          splashFactory: InkRipple.splashFactory,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Stack(
              children: [
                // Gloss on the upper half of the pill.
                Positioned(
                  top: 2,
                  left: 14,
                  right: 14,
                  height: 14,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.white.withValues(alpha: filled ? 0.6 : (dark ? 0.35 : 0.8)), _w0],
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Liquid navigation bar
// ─────────────────────────────────────────────────────────────────────────

/// Floating water bar. The active destination rides in a raised droplet that
/// springs between items, stretching while it moves and wobbling when it lands.
class LiquidNavBar extends StatefulWidget {
  const LiquidNavBar({super.key, required this.items, required this.index, required this.onTap});
  final List<({IconData icon, String label})> items;
  final int index;
  final ValueChanged<int> onTap;

  @override
  State<LiquidNavBar> createState() => _LiquidNavBarState();
}

class _LiquidNavBarState extends State<LiquidNavBar> with SingleTickerProviderStateMixin {
  // Logical index of the droplet (animated with a spring; may overshoot).
  late final AnimationController _pos = AnimationController.unbounded(vsync: this, value: widget.index.toDouble());

  @override
  void didUpdateWidget(LiquidNavBar old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) {
      if (LiquidMotion.enabled) {
        _pos.animateWith(
          SpringSimulation(const SpringDescription(mass: 1, stiffness: 150, damping: 9.5), _pos.value, widget.index.toDouble(), _pos.velocity),
        );
      } else {
        _pos.value = widget.index.toDouble();
      }
    }
  }

  @override
  void dispose() {
    _pos.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const total = 94.0, barH = 70.0, bubble = 64.0;
    final n = widget.items.length;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final sem = context.sem;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      height: total,
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: barH,
                child: LiquidCard(
                  inset: 0,
                  blur: true,
                  radius: 36,
                  amplitude: 1.6,
                  seed: 3.1,
                  beads: const [],
                  padding: EdgeInsets.zero,
                  child: const SizedBox.expand(),
                ),
              ),
              Positioned.fill(
                child: Row(
                  children: [
                    for (var i = 0; i < n; i++)
                      Expanded(
                        child: _NavItem(
                          icon: widget.items[i].icon,
                          label: widget.items[i].label,
                          selected: widget.index == i,
                          onTap: () => widget.onTap(i),
                        ),
                      ),
                  ],
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _pos,
                    builder: (context, _) {
                      final p = _pos.value;
                      final vis = rtl ? (n - 1) - p : p;
                      final cx = w * (vis + 0.5) / n;
                      final v = _pos.isAnimating ? _pos.velocity.abs() : 0.0;
                      final stretch = (v * 0.07).clamp(0.0, 0.42);
                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned(
                            left: cx - bubble / 2,
                            top: 0,
                            width: bubble,
                            height: bubble,
                            child: Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.diagonal3Values(1 + stretch, 1 / (1 + stretch * 0.9), 1),
                              child: LiquidBubble(
                                size: bubble,
                                amplitude: 2.4,
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 260),
                                  switchInCurve: Curves.easeOutBack,
                                  transitionBuilder: (child, a) => ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: child)),
                                  child: Icon(
                                    widget.items[widget.index.clamp(0, n - 1)].icon,
                                    key: ValueKey(widget.index),
                                    size: 28,
                                    color: sem.accentText,
                                    shadows: [Shadow(color: sem.accentText.withValues(alpha: dark ? 0.6 : 0.35), blurRadius: 12)],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.icon, required this.label, required this.selected, required this.onTap});
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final on = dark ? Tk.textDark : Tk.textLight;
    final fg = selected ? on : context.sem.mutedText;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            SizedBox(
              height: 30,
              child: selected
                  ? null
                  : Icon(icon, size: 24, color: fg),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: fg, fontWeight: selected ? FontWeight.w800 : FontWeight.w500, fontSize: 11.5, height: 1.3),
            ),
            const SizedBox(height: 11),
          ],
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

/// 48dp glass bead used for every round bar button.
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
        gradient: RadialGradient(
          center: const Alignment(-0.4, -0.5),
          radius: 1.1,
          colors: dark ? [Colors.white.withValues(alpha: 0.34), Colors.white.withValues(alpha: 0.05)] : [Colors.white, Colors.white.withValues(alpha: 0.42)],
        ),
        border: Border.all(color: context.sem.glassRim.withValues(alpha: dark ? 0.7 : 1), width: 1.3),
        boxShadow: [BoxShadow(color: context.sem.glassShade, blurRadius: 14, offset: const Offset(0, 6))],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          splashFactory: InkRipple.splashFactory,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  top: 4,
                  left: 11,
                  right: 11,
                  height: 12,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.white.withValues(alpha: dark ? 0.5 : 0.9), const Color(0x00FFFFFF)],
                        ),
                      ),
                    ),
                  ),
                ),
                child,
              ],
            ),
          ),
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
        boxShadow: [BoxShadow(color: Tk.accent.withValues(alpha: 0.45), blurRadius: 26, offset: const Offset(0, 10)), BoxShadow(color: Colors.white.withValues(alpha: 0.25), blurRadius: 2, offset: const Offset(0, -1))],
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
