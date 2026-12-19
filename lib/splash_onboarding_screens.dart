import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tawfeeri/add_forms.dart';
import 'package:tawfeeri/common_widgets.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:tawfeeri/models.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/profile_photo.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/storage_service.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/tr.dart';
import 'package:tawfeeri/design_kit.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> with TickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final AnimationController _exit;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 4200));
    _exit = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _ctrl.forward().whenComplete(() {
      Future.delayed(const Duration(milliseconds: 250), _navigate);
    });
  }

  /// Plays the exit flood so the animation flows into the next screen, then navigates.
  Future<void> _navigate() async {
    if (!mounted || _navigated) return;
    _navigated = true;
    await _exit.forward();
    if (!mounted) return;
    final done = ref.read(settingsControllerProvider).onboardingDone;
    context.go(done ? '/home' : '/onboarding');
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _exit.dispose();
    super.dispose();
  }

  double _t(double begin, double end, [Curve curve = Curves.easeOut]) => Interval(begin, end, curve: curve).transform(_ctrl.value);

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return Scaffold(
      backgroundColor: Tk.bgDark,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (_navigated) return;
          _ctrl.stop();
          _ctrl.value = 1;
          _navigate();
        },
        child: LayoutBuilder(
          builder: (context, c) {
            final w = c.maxWidth, h = c.maxHeight;
            final logoW = math.min(w * 0.74, 300.0);
            final logoH = logoW * 309 / 512;
            final logoRect = Rect.fromLTWH((w - logoW) / 2, h * 0.5 - logoH * 0.5 - 30, logoW, logoH);
            return Stack(
              fit: StackFit.expand,
              children: [
                const AppBackdropAlways(child: SizedBox.expand()),
                AnimatedBuilder(
                  animation: Listenable.merge([_ctrl, _exit]),
                  builder: (context, _) {
                    final ex = Curves.easeIn.transform(_exit.value);
                    final fill = _t(0.27, 0.80, Curves.easeInOutCubic);
                    final land = _t(0.03, 0.22, Curves.easeInQuad);
                    final pouring = land >= 1 && _ctrl.value < 0.9;
                    final titleP = _t(0.74, 0.92);
                    final tagP = _t(0.82, 0.98);
                    final footP = _t(0.88, 1.0);
                    final settle = _t(0.80, 1.0, Curves.easeOutBack);
                    // The bowl shivers while water lands in it.
                    final shake = pouring ? math.sin(_ctrl.value * math.pi * 150) * 1.1 : 0.0;
                    final surface = _SplashGeo.surfaceY(logoRect, fill);
                    return Opacity(
                      opacity: (1 - ex).clamp(0.0, 1.0),
                      child: Transform.scale(
                        scale: 1 + 0.18 * ex,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            // Water inside the bowl.
                            RepaintBoundary(
                              child: CustomPaint(painter: _BowlPainter(t: _ctrl.value, rect: logoRect, fill: fill, poured: land >= 1)),
                            ),
                            // The gold bowl itself.
                            Positioned(
                              left: logoRect.left,
                              top: logoRect.top,
                              width: logoRect.width,
                              height: logoRect.height,
                              child: Transform.translate(
                                offset: Offset(0, shake),
                                child: Transform.scale(
                                  scale: 0.97 + 0.03 * settle.clamp(0.0, 1.2),
                                  child: Opacity(
                                    opacity: 0.42 + 0.58 * _t(0.2, 0.85),
                                    child: Image.asset('assets/splash_mark.png', fit: BoxFit.contain),
                                  ),
                                ),
                              ),
                            ),
                            // The stream and the splash.
                            RepaintBoundary(
                              child: CustomPaint(
                                painter: _StreamPainter(t: _ctrl.value, cx: logoRect.center.dx, impactY: surface),
                              ),
                            ),
                            // Title.
                            Positioned(
                              left: 0,
                              right: 0,
                              top: logoRect.bottom + 34,
                              child: Column(
                                children: [
                                  Opacity(
                                    opacity: titleP,
                                    child: Transform.translate(
                                      offset: Offset(0, (1 - titleP) * 22),
                                      child: ShaderMask(
                                        shaderCallback: (r) {
                                          final s = _t(0.78, 1.0) * 1.6 - 0.3;
                                          return LinearGradient(
                                            colors: const [Tk.accentOnDark, Colors.white, Tk.accentOnDark],
                                            stops: [(s - 0.22).clamp(0.0, 1.0), s.clamp(0.0, 1.0), (s + 0.22).clamp(0.0, 1.0)],
                                          ).createShader(r);
                                        },
                                        child: Text(
                                          l10n.appTitle,
                                          style: context.tt.headlineMedium?.copyWith(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: (1 - titleP) * 8,
                                            shadows: [Shadow(color: Tk.accent.withValues(alpha: 0.5), blurRadius: 18)],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: Tk.s8),
                                  Opacity(
                                    opacity: tagP,
                                    child: Transform.translate(
                                      offset: Offset(0, (1 - tagP) * 14),
                                      child: Text(l10n.appTagline, style: context.tt.bodyMedium?.copyWith(color: context.sem.accentText)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Align(
                              alignment: Alignment.bottomCenter,
                              child: SafeArea(
                                child: Opacity(
                                  opacity: footP,
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: Tk.s24),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(l10n.poweredBy, style: context.tt.labelMedium?.copyWith(color: Tk.mutedDark)),
                                        const SizedBox(height: 4),
                                        Text(l10n.offlineBadge, style: context.tt.labelSmall?.copyWith(color: context.sem.accentText)),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                // Exit: the screen floods with water and the app rises out of it.
                IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _exit,
                    builder: (_, __) => CustomPaint(painter: _FloodPainter(Curves.easeInOutCubic.transform(_exit.value), _ctrl.value)),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

double _hash(int i, [double salt = 0]) => (math.sin(i * 12.9898 + salt * 78.233 + 4.1) * 43758.5453).abs() % 1.0;

double _smooth(double a, double b, double x) {
  final k = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return k * k * (3 - 2 * k);
}

/// Geometry of the bowl in splash_mark.png (512 x 309 source pixels).
class _SplashGeo {
  static Offset p(Rect r, double x, double y) => Offset(r.left + x * r.width / 512, r.top + y * r.height / 309);

  /// The inside of the bowl: the opening ellipse plus the curved body.
  static Path vessel(Rect r) {
    final ell = Path()..addOval(Rect.fromPoints(p(r, 22, 106), p(r, 490, 200)));
    final body = Path()
      ..moveTo(p(r, 58, 186).dx, p(r, 58, 186).dy)
      ..cubicTo(p(r, 92, 242).dx, p(r, 92, 242).dy, p(r, 128, 258).dx, p(r, 128, 258).dy, p(r, 152, 267).dx, p(r, 152, 267).dy)
      ..lineTo(p(r, 360, 267).dx, p(r, 360, 267).dy)
      ..cubicTo(p(r, 384, 258).dx, p(r, 384, 258).dy, p(r, 420, 242).dx, p(r, 420, 242).dy, p(r, 454, 186).dx, p(r, 454, 186).dy)
      ..close();
    return Path.combine(PathOperation.union, ell, body);
  }

  /// Water surface height for a fill level 0..1.
  static double surfaceY(Rect r, double fill) {
    final bottom = r.top + 267 * r.height / 309;
    final top = r.top + 148 * r.height / 309;
    return bottom - (bottom - top) * fill;
  }
}

/// Golden water that fills the bowl: two moving wave layers, a bright
/// meniscus, rising bubbles, impact ripples and a final shock-ring.
class _BowlPainter extends CustomPainter {
  _BowlPainter({required this.t, required this.rect, required this.fill, required this.poured});
  final double t, fill;
  final Rect rect;
  final bool poured;

  @override
  void paint(Canvas canvas, Size size) {
    final vessel = _SplashGeo.vessel(rect);
    final sy = rect.height / 309;
    final y0 = _SplashGeo.surfaceY(rect, fill);

    // Warm glow that grows with the water.
    if (fill > 0) {
      final c = rect.center;
      canvas.drawCircle(
        c,
        rect.width * 0.75,
        Paint()
          ..shader = RadialGradient(colors: [Tk.accent.withValues(alpha: 0.22 * fill), Tk.accent.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: c, radius: rect.width * 0.75)),
      );
    }

    if (fill > 0.001) {
      final ph = t * math.pi * 2 * 9;
      final amp = (fill < 1 ? 5.0 * math.sin(fill * math.pi).clamp(0.3, 1.0) : 1.6) * sy * 1.2 + (poured && fill < 1 ? 2.4 * sy : 0);
      Path wave(double yy, double a, double phase, double freq) {
        final p = Path()..moveTo(rect.left - 6, rect.bottom + 6);
        for (double x = rect.left - 6; x <= rect.right + 6; x += 5) {
          final u = (x - rect.left) / rect.width;
          p.lineTo(x, yy + math.sin(u * math.pi * freq + phase) * a + math.sin(u * math.pi * freq * 2.3 - phase * 1.3) * a * 0.3);
        }
        p.lineTo(rect.right + 6, rect.bottom + 6);
        p.close();
        return p;
      }

      canvas.save();
      canvas.clipPath(vessel);
      final body = Rect.fromLTRB(rect.left, y0 - 12, rect.right, rect.bottom);
      canvas.drawPath(wave(y0 - 3 * sy, amp, ph + 1.7, 3.0), Paint()..color = const Color(0x55FFE2A0));
      canvas.drawPath(
        wave(y0, amp * 0.85, -ph, 2.4),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xB8FFE9B8), Color(0x99F2B84B), Color(0xB3D79A2B)],
            stops: [0, 0.5, 1],
          ).createShader(body),
      );
      // Bright meniscus.
      final line = Path();
      for (double x = rect.left; x <= rect.right; x += 4) {
        final u = (x - rect.left) / rect.width;
        final y = y0 + math.sin(u * math.pi * 2.4 - ph) * amp * 0.85 + math.sin(u * math.pi * 5.5 + ph * 1.3) * amp * 0.25;
        x == rect.left ? line.moveTo(x, y) : line.lineTo(x, y);
      }
      canvas.drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: 0.9),
      );
      canvas.drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10
          ..color = Colors.white.withValues(alpha: 0.22)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      // Glass gloss down the left wall of the water.
      final gloss = Rect.fromLTWH(rect.left + rect.width * 0.1, y0, rect.width * 0.05, rect.bottom - y0);
      canvas.drawRect(
        gloss,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.22)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      // Bubbles rising through the water.
      for (var i = 0; i < 9; i++) {
        final k = (t * 2.2 + _hash(i, 1)) % 1.0;
        final x = rect.left + rect.width * (0.18 + 0.64 * _hash(i, 2)) + math.sin(k * math.pi * 4 + i) * 4;
        final yb = rect.bottom - (rect.bottom - y0) * k;
        final r = (1.6 + _hash(i, 3) * 2.8) * (rect.width / 300);
        canvas.drawCircle(
          Offset(x, yb),
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1
            ..color = Colors.white.withValues(alpha: 0.75 * (1 - k * 0.6)),
        );
        canvas.drawCircle(Offset(x - r * 0.3, yb - r * 0.3), r * 0.25, Paint()..color = Colors.white.withValues(alpha: 0.8));
      }
      // Ripples spreading from the point where the stream lands.
      if (poured && t < 0.9) {
        for (var k = 0; k < 3; k++) {
          final p = ((t * 4.2) + k / 3) % 1.0;
          final rr = Rect.fromCenter(center: Offset(rect.center.dx, y0), width: 30 + rect.width * 0.8 * p, height: 8 + rect.height * 0.22 * p);
          canvas.drawOval(
            rr,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.2 * (1 - p) + 0.5
              ..color = Colors.white.withValues(alpha: 0.8 * (1 - p)),
          );
        }
      }
      canvas.restore();
    }

    // Once full, the whole opening becomes a shining water surface.
    final full = _smooth(0.88, 1.0, fill);
    if (full > 0) {
      final ell = Rect.fromPoints(_SplashGeo.p(rect, 30, 112), _SplashGeo.p(rect, 482, 196));
      canvas.drawOval(
        ell,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.3, -0.5),
            colors: [Colors.white.withValues(alpha: 0.5 * full), const Color(0xFFF2B84B).withValues(alpha: 0.28 * full)],
          ).createShader(ell),
      );
      canvas.drawOval(
        ell,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Colors.white.withValues(alpha: 0.7 * full),
      );
    }

    // Shock-ring when the bowl is full.
    final ring = _smooth(0.80, 1.0, t);
    if (ring > 0 && ring < 1) {
      final e = Curves.easeOut.transform(ring);
      canvas.drawOval(
        Rect.fromCenter(center: rect.center.translate(0, rect.height * 0.12), width: rect.width * (1 + 1.1 * e), height: rect.height * (0.9 + 1.0 * e)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * (1 - e) + 0.5
          ..color = Tk.accentOnDark.withValues(alpha: 0.55 * (1 - e)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BowlPainter old) => old.t != t || old.fill != fill || old.rect != rect;
}

/// A thick stream of liquid glass that falls from the top edge into the bowl,
/// splashes with a crown of ballistic droplets, then thins out and drains.
class _StreamPainter extends CustomPainter {
  _StreamPainter({required this.t, required this.cx, required this.impactY});
  final double t, cx, impactY;

  static const double _start = 0.03, _land = 0.22, _drain = 0.76, _gone = 0.9;

  @override
  void paint(Canvas canvas, Size size) {
    final land = ((t - _start) / (_land - _start)).clamp(0.0, 1.0);
    final headY = impactY * Curves.easeInQuad.transform(land);
    final drain = ((t - _drain) / (_gone - _drain)).clamp(0.0, 1.0);
    final tailY = impactY * Curves.easeInQuad.transform(drain);
    if (t < _start || tailY >= impactY - 1) return;

    final ph = t * math.pi * 26;
    // Thinner while it drains, fatter when it is gushing.
    final gush = 1 - 0.45 * drain;
    double xAt(double y) => cx + math.sin(y * 0.03 + ph) * 3.0;
    double wAt(double y) => (12 + 2.6 * math.sin(y * 0.045 - ph * 1.5)) * gush * (1 - 0.3 * (1 - land));

    final left = <Offset>[];
    final right = <Offset>[];
    const step = 6.0;
    for (var y = tailY; y <= headY; y += step) {
      left.add(Offset(xAt(y) - wAt(y), y));
      right.add(Offset(xAt(y) + wAt(y), y));
    }
    left.add(Offset(xAt(headY) - wAt(headY), headY));
    right.add(Offset(xAt(headY) + wAt(headY), headY));
    if (left.length < 2) return;
    final body = Path()..moveTo(left.first.dx, left.first.dy);
    for (final p in left.skip(1)) {
      body.lineTo(p.dx, p.dy);
    }
    final hw = wAt(headY);
    body.arcToPoint(right.last, radius: Radius.circular(hw), clockwise: false);
    for (final p in right.reversed.skip(1)) {
      body.lineTo(p.dx, p.dy);
    }
    body.close();
    final bounds = Rect.fromLTRB(cx - 34, tailY, cx + 34, headY + hw);

    // Glow.
    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..color = Colors.white.withValues(alpha: 0.18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    // Refractive body: bright edges, clear middle.
    canvas.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xCCFFFFFF), Color(0x26BFD9FF), Color(0x14FFFFFF), Color(0x80FFFFFF)],
          stops: [0, 0.3, 0.65, 1],
        ).createShader(bounds),
    );
    canvas.save();
    canvas.clipPath(body);
    // Swells travelling down the stream.
    for (var i = 0; i < 5; i++) {
      final k = (t * 3.4 + i * 0.2) % 1.0;
      final y = tailY + (headY - tailY) * k;
      final r = wAt(y) * 1.25;
      canvas.drawCircle(Offset(xAt(y), y), r, Paint()..color = Colors.white.withValues(alpha: 0.14));
      canvas.drawCircle(
        Offset(xAt(y), y),
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = Colors.white.withValues(alpha: 0.5),
      );
    }
    // Inner shade on the right.
    final shade = Path()..moveTo(xAt(tailY) + wAt(tailY) * 0.35, tailY);
    for (var y = tailY; y <= headY; y += step) {
      shade.lineTo(xAt(y) + wAt(y) * 0.35, y);
    }
    canvas.drawPath(
      shade,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = Colors.black.withValues(alpha: 0.16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.restore();
    // Rim and specular streak.
    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = const Color(0xE6FFFFFF),
    );
    final streak = Path()..moveTo(xAt(tailY) - wAt(tailY) * 0.4, tailY);
    for (var y = tailY; y <= headY - 4; y += step) {
      streak.lineTo(xAt(y) - wAt(y) * 0.4, y);
    }
    canvas.drawPath(
      streak,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xE6FFFFFF),
    );

    // Droplets flung off the sides of the stream.
    for (var i = 0; i < 8; i++) {
      final k = (t * 3.2 + i * 0.137) % 1.0;
      final y = tailY + (headY - tailY) * k;
      final side = i.isEven ? -1.0 : 1.0;
      final c = Offset(xAt(y) + side * (wAt(y) + 6 + k * 16 + (i % 3) * 3), y);
      paintWaterBead(canvas, c, 1.8 + (i % 3) * 0.9, true, alpha: 0.9);
    }

    // Splash at the surface.
    if (land >= 1) {
      final act = _smooth(0.22, 0.27, t) * (1 - _smooth(0.84, 0.9, t));
      if (act > 0) {
        // A bright lip where the stream meets the water.
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, impactY), width: 70 + 30 * math.sin(ph), height: 14),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.55 * act)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
        const air = 0.6;
        for (var i = 0; i < 18; i++) {
          final k = ((t - 0.22) / 0.06 + i / 18.0) % 1.0;
          final a = -math.pi / 2 + (_hash(i, 5) - 0.5) * 2.0;
          final v = 120 + _hash(i, 6) * 150;
          final tt = k * air;
          final pos = Offset(cx + math.cos(a) * v * tt, impactY + math.sin(a) * v * tt + 0.5 * 420 * tt * tt);
          final r = (1.6 + _hash(i, 7) * 2.6) * (1 - 0.5 * k);
          paintWaterBead(canvas, pos, r, true, alpha: (1 - k * k) * act);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _StreamPainter old) => old.t != t || old.impactY != impactY || old.cx != cx;
}

/// Exit: a wall of water rises from the bottom and covers the screen.
class _FloodPainter extends CustomPainter {
  _FloodPainter(this.p, this.t);
  final double p, t;

  @override
  void paint(Canvas canvas, Size size) {
    if (p <= 0) return;
    final ph = (t + p) * math.pi * 14;
    final base = size.height * (1 - p) - 30 * p;
    final path = Path()..moveTo(0, size.height + 4);
    path.lineTo(0, base);
    for (double x = 0; x <= size.width + 6; x += 6) {
      final u = x / size.width;
      path.lineTo(x, base + math.sin(u * math.pi * 3 + ph) * 16 * (1 - p * 0.6) + math.sin(u * math.pi * 7 - ph * 1.4) * 5);
    }
    path.lineTo(size.width, size.height + 4);
    path.close();
    final rect = Rect.fromLTWH(0, base - 30, size.width, size.height - base + 40);
    canvas.drawPath(path.shift(const Offset(0, -10)), Paint()..color = Tk.accent.withValues(alpha: 0.18 * (1 - p)));
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF26364A), Tk.bgDark],
          stops: [0, 0.35],
        ).createShader(rect),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.white.withValues(alpha: 0.75 * (1 - p * 0.7)),
    );
    // Foam bubbles along the crest.
    for (var i = 0; i < 12; i++) {
      final x = size.width * (i + _hash(i, 9)) / 12;
      final u = x / size.width;
      final y = base + math.sin(u * math.pi * 3 + ph) * 16 * (1 - p * 0.6) - 6 - (_hash(i, 4) * 26) * p;
      paintWaterBead(canvas, Offset(x, y), 2 + _hash(i, 8) * 4, true, alpha: 0.85 * (1 - p * 0.6));
    }
  }

  @override
  bool shouldRepaint(covariant _FloodPainter old) => old.p != p || old.t != t;
}

/// First-run flow: 1) name + profile photo, 2) budget, 3) household members,
/// 4-6) quick tour.
/// Every step can be skipped; whatever was entered is saved when it ends.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const int _pageCount = 6;
  static const int _budgetPage = 1;
  static const int _householdPage = 2;
  static const int _maxMembers = 20;
  static const int _maxBudgetMinor = 10000000000; // 100,000,000 in major units

  final _controller = PageController();
  final _nameCtrl = TextEditingController();
  final _budgetCtrl = TextEditingController();
  final _allergyCtrl = TextEditingController();
  final _dislikeCtrl = TextEditingController();

  /// Members per age group; portion factors match the member form.
  final Map<String, int> _counts = {'adult': 1, 'teen': 0, 'child': 0, 'senior': 0};
  static const Map<String, double> _factors = {'adult': 1.0, 'teen': 0.85, 'child': 0.5, 'senior': 0.8};
  static const List<String> _groupOrder = ['adult', 'teen', 'child', 'senior'];
  int _page = 0;
  bool _visitedHousehold = false; // members are only created if this step was seen
  String _period = 'monthly';
  String? _budgetError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _budgetCtrl.addListener(() {
      if (mounted) setState(() => _budgetError = null);
    });
    _restorePhoto();
  }

  /// After a reinstall the photo may still be in Tawfeeri APP/Profile.
  Future<void> _restorePhoto() async {
    if (ref.read(settingsControllerProvider).avatarPath.isNotEmpty) return;
    final path = await StorageService.restoreProfilePhoto();
    if (path == null || !mounted) return;
    if (ref.read(settingsControllerProvider).avatarPath.isEmpty) {
      await ref.read(settingsControllerProvider.notifier).setAvatarPath(path);
    }
  }

  /// The typed budget, or null when empty / not a usable amount.
  Money? _validBudget() {
    final text = _budgetCtrl.text.trim();
    if (text.isEmpty) return null;
    final m = Money.tryParse(text);
    if (m == null || m.minor <= 0 || m.minor > _maxBudgetMinor) return null;
    return m;
  }

  bool get _budgetTextInvalid => _budgetCtrl.text.trim().isNotEmpty && _validBudget() == null;

  int get _totalMembers => _counts.values.fold<int>(0, (a, b) => a + b);

  /// Same rule the meal planner uses: sum of portions, rounded up, 1..20.
  int get _servings {
    var sum = 0.0;
    _counts.forEach((g, n) => sum += n * (_factors[g] ?? 1.0));
    return sum.ceil().clamp(1, _maxMembers);
  }

  void _changeCount(String group, int delta) {
    final next = (_counts[group] ?? 0) + delta;
    if (next < 0) return;
    if (delta > 0 && _totalMembers >= _maxMembers) return;
    setState(() => _counts[group] = next);
  }

  String _groupLabel(AppL10n l10n, String group) => switch (group) {
        'teen' => l10n.ageTeen,
        'child' => l10n.ageChild,
        'senior' => l10n.ageSenior,
        _ => l10n.ageAdult,
      };

  /// Members to create, built before any await so the context is still valid.
  List<HouseholdMember> _buildMembers(AppL10n l10n, String userName) {
    final now = DateTime.now().toUtc().toIso8601String();
    final out = <HouseholdMember>[];
    for (final g in _groupOrder) {
      final n = _counts[g] ?? 0;
      for (var i = 1; i <= n; i++) {
        final isUser = g == 'adult' && i == 1 && userName.isNotEmpty;
        out.add(HouseholdMember(
          name: isUser ? userName : '${_groupLabel(l10n, g)} $i',
          ageGroup: g,
          portionFactor: _factors[g] ?? 1.0,
          createdAt: now,
        ));
      }
    }
    return out;
  }

  /// "peanuts، shrimp" -> ['peanuts', 'shrimp'] (comma / Arabic comma / newline).
  List<String> _tokens(String text) {
    final seen = <String>{};
    final out = <String>[];
    for (final raw in text.split(RegExp(r'[,،؛;\n]'))) {
      final t = raw.trim();
      if (t.isEmpty || t.length > 40) continue;
      if (seen.add(t.toLowerCase())) out.add(t);
      if (out.length >= 20) break;
    }
    return out;
  }

  Future<void> _saveHousehold(List<HouseholdMember> members) async {
    final repo = ref.read(householdRepoProvider);
    // Never duplicate people if the flow is ever run on a database that has some.
    if ((await repo.getMembers()).isEmpty) {
      for (final m in members) {
        await repo.saveMember(m);
      }
    }
    final existing = await repo.getPreferences();
    bool has(String type, String value) =>
        existing.any((p) => p.type == type && p.value.toLowerCase() == value.toLowerCase());
    for (final v in _tokens(_allergyCtrl.text)) {
      if (!has('allergy', v)) await repo.addPreference(FoodPreference(type: 'allergy', value: v));
    }
    for (final v in _tokens(_dislikeCtrl.text)) {
      if (!has('dislike', v)) await repo.addPreference(FoodPreference(type: 'dislike', value: v));
    }
  }

  void _animateTo(int page) => _controller.animateToPage(
        page,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );

  void _next() {
    if (_page == _budgetPage && _budgetTextInvalid) {
      setState(() => _budgetError = tr(context, 'اكتب مبلغاً صحيحاً أو اترك الخانة فارغة', 'Enter a valid amount or leave it empty'));
      return;
    }
    if (_page < _pageCount - 1) {
      _animateTo(_page + 1);
    } else {
      _finish();
    }
  }

  void _back() {
    if (_page > 0) _animateTo(_page - 1);
  }

  Future<void> _finish() async {
    if (_saving) return;
    setState(() => _saving = true);
    final notifier = ref.read(settingsControllerProvider.notifier);
    final name = _nameCtrl.text.trim();
    final members = _visitedHousehold ? _buildMembers(AppL10n.of(context), name) : <HouseholdMember>[];
    if (name.isNotEmpty) await notifier.setUserName(name);

    final budget = _validBudget();
    var budgetFailed = false;
    if (budget != null) {
      try {
        await ref.read(budgetRepoProvider).setBudget(Budget(
              period: _period,
              amount: budget,
              startDate: DateTime.now().toIso8601String().substring(0, 10),
            ));
        ref.invalidate(budgetSummaryProvider);
      } catch (_) {
        budgetFailed = true;
      }
    }

    var householdFailed = false;
    try {
      await _saveHousehold(members);
    } catch (_) {
      householdFailed = true;
    }
    refreshAllData(ref);

    await notifier.completeOnboarding();
    if (!mounted) return;
    if (budgetFailed || householdFailed) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(budgetFailed
            ? tr(context, 'تعذّر حفظ الميزانية، يمكنك تحديدها لاحقاً من الشاشة الرئيسية',
                'Could not save the budget, you can set it later from the home screen')
            : tr(context, 'تعذّر حفظ أفراد الأسرة، يمكنك إضافتهم لاحقاً من الإعدادات',
                'Could not save the household, you can add it later from settings')),
      ));
    }
    context.go('/home');
  }

  @override
  void dispose() {
    _controller.dispose();
    _nameCtrl.dispose();
    _budgetCtrl.dispose();
    _allergyCtrl.dispose();
    _dislikeCtrl.dispose();
    super.dispose();
  }

  // ───────────────────────────── page building blocks ─────────────────────────────

  Widget _hero(IconData icon) => LiquidBubble(
        size: 140,
        child: Icon(icon, size: 58, color: context.sem.accentText),
      );

  Widget _pageBody(List<Widget> children) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: Tk.s32, vertical: Tk.s16),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: MediaQuery.sizeOf(context).height * 0.55),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: children),
        ),
      );

  Widget _heading(String title, String desc) => Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: context.tt.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: Tk.s12),
          Text(
            desc,
            textAlign: TextAlign.center,
            style: context.tt.bodyLarge?.copyWith(color: context.sem.mutedText, height: 1.6),
          ),
        ],
      );

  InputDecoration _fieldDecoration(String label, String hint, {IconData icon = LucideIcons.user}) => InputDecoration(
        labelText: label,
        hintText: hint,
        counterText: '',
        prefixIcon: Icon(icon, color: context.sem.accentText),
        filled: true,
        fillColor: context.sem.glassFill,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide(color: context.sem.mutedText),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide(color: context.sem.softBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: const BorderSide(color: Tk.accent, width: 1.8),
        ),
      );

  // Step 1: name + profile photo.
  Widget _profilePage(DS ds, String avatarPath) {
    final name = _nameCtrl.text.trim();
    return _pageBody([
      ProfileAvatar(
        path: avatarPath,
        size: 132,
        initial: name.isEmpty ? null : name.characters.first.toUpperCase(),
        fallback: Icon(LucideIcons.userCheck, size: 58, color: context.sem.accentText),
        showBadge: true,
        onTap: () => changeProfilePhoto(context, ref),
      ),
      const SizedBox(height: Tk.s12),
      TextButton.icon(
        onPressed: () => changeProfilePhoto(context, ref),
        icon: const Icon(Icons.add_a_photo_outlined, size: 18),
        label: Text(avatarPath.isEmpty
            ? tr(context, 'إضافة صورة شخصية', 'Add a profile photo')
            : tr(context, 'تغيير الصورة', 'Change photo')),
      ),
      const SizedBox(height: Tk.s16),
      _heading(ds.nameTitle, ds.nameDesc),
      const SizedBox(height: Tk.s24),
      TextField(
        controller: _nameCtrl,
        textAlign: TextAlign.center,
        textInputAction: TextInputAction.next,
        textCapitalization: TextCapitalization.words,
        maxLength: 24,
        style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => _next(),
        decoration: _fieldDecoration(ds.nameLabel, ds.nameHint),
      ),
      const SizedBox(height: 4),
      Text(
        '${ds.nameSkipNote} • ${tr(context, 'الصورة محفوظة في مجلد Tawfeeri APP', 'Your photo is kept in the Tawfeeri APP folder')}',
        textAlign: TextAlign.center,
        style: context.tt.labelMedium?.copyWith(color: context.sem.mutedText),
      ),
    ]);
  }

  List<int> get _quickAmounts => switch (_period) {
        'daily' => const [50, 100, 150, 200, 300],
        'weekly' => const [500, 1000, 1500, 2000, 3000],
        _ => const [2000, 3000, 5000, 8000, 10000],
      };

  String? _perDayHint() {
    final m = _validBudget();
    if (m == null) return null;
    switch (_period) {
      case 'weekly':
        return tr(context, 'يعني حوالي ${formatMoney(Money((m.minor / 7).round()), context)} في اليوم',
            'About ${formatMoney(Money((m.minor / 7).round()), context)} per day');
      case 'monthly':
        return tr(context, 'يعني حوالي ${formatMoney(Money((m.minor / 30).round()), context)} في اليوم',
            'About ${formatMoney(Money((m.minor / 30).round()), context)} per day');
      default:
        return tr(context, 'يعني حوالي ${formatMoney(Money(m.minor * 30), context)} في الشهر',
            'About ${formatMoney(Money(m.minor * 30), context)} per month');
    }
  }

  // Step 2: budget.
  Widget _budgetStep(AppL10n l10n) {
    final name = _nameCtrl.text.trim();
    final hint = _perDayHint();
    return _pageBody([
      _hero(LucideIcons.wallet),
      const SizedBox(height: Tk.s24),
      _heading(
        name.isEmpty
            ? tr(context, 'حدد ميزانيتك', 'Set your budget')
            : tr(context, 'حدد ميزانيتك يا $name', 'Set your budget, $name'),
        tr(context, 'اختر الفترة واكتب المبلغ الذي تريد الالتزام به، وسنتابع مصروفاتك معك أولاً بأول.',
            'Pick a period and enter the amount you want to stick to, and we will track your spending as you go.'),
      ),
      const SizedBox(height: Tk.s24),
      GlassSegments<String>(
        value: _period,
        onChanged: (v) => setState(() => _period = v),
        items: [
          (value: 'daily', label: l10n.periodDaily),
          (value: 'weekly', label: l10n.periodWeekly),
          (value: 'monthly', label: l10n.periodMonthly),
        ],
      ),
      const SizedBox(height: Tk.s16),
      AmountField(controller: _budgetCtrl, label: l10n.budgetAmount, quick: _quickAmounts),
      if (_budgetError != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(_budgetError!, textAlign: TextAlign.center, style: context.tt.bodyMedium?.copyWith(color: context.cs.error)),
        )
      else if (hint != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(hint, textAlign: TextAlign.center, style: context.tt.bodyMedium?.copyWith(color: context.sem.accentText, fontWeight: FontWeight.w700)),
        ),
      Text(
        tr(context, 'يمكنك تخطي هذه الخطوة وتحديد الميزانية لاحقاً', 'You can skip this step and set the budget later'),
        textAlign: TextAlign.center,
        style: context.tt.labelMedium?.copyWith(color: context.sem.mutedText),
      ),
    ]);
  }

  static const Map<String, IconData> _groupIcons = {
    'adult': Icons.person,
    'teen': Icons.face,
    'child': Icons.child_care,
    'senior': Icons.elderly,
  };

  Widget _roundButton(IconData icon, VoidCallback? onTap) => SizedBox(
        width: 40,
        height: 40,
        child: OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.zero,
            shape: const CircleBorder(),
            side: BorderSide(color: onTap == null ? context.sem.softBorder : context.sem.accentText, width: 1.4),
          ),
          child: Icon(icon, size: 20, color: onTap == null ? context.sem.mutedText : context.sem.accentText),
        ),
      );

  Widget _memberCounter(AppL10n l10n, String group) {
    final count = _counts[group] ?? 0;
    final canAdd = _totalMembers < _maxMembers;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: glassDecoration(context, radius: 24, glow: count > 0),
      child: Row(
        children: [
          IconOrb(icon: _groupIcons[group]!, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_groupLabel(l10n, group), style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                Text(
                  tr(context, 'الحصة ×${fmtNum(_factors[group] ?? 1.0)}', 'Portion ×${fmtNum(_factors[group] ?? 1.0)}'),
                  style: context.tt.labelMedium?.copyWith(color: context.sem.mutedText),
                ),
              ],
            ),
          ),
          _roundButton(Icons.remove, count > 0 ? () => _changeCount(group, -1) : null),
          SizedBox(
            width: 38,
            child: Text('$count', textAlign: TextAlign.center, style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          ),
          _roundButton(Icons.add, canAdd ? () => _changeCount(group, 1) : null),
        ],
      ),
    );
  }

  // Step 3: household members.
  Widget _householdStep(AppL10n l10n) {
    final total = _totalMembers;
    return _pageBody([
      _hero(LucideIcons.users),
      const SizedBox(height: Tk.s24),
      _heading(
        tr(context, 'كم عدد أفراد أسرتك؟', 'How many people are in your household?'),
        tr(context, 'اختر عدد الأفراد في كل فئة، وسنضبط الحصص واقتراحات الوجبات عليها.',
            'Choose how many people are in each group and we will adjust portions and meal suggestions.'),
      ),
      const SizedBox(height: Tk.s24),
      for (final g in _groupOrder) _memberCounter(l10n, g),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(
          total == 0
              ? tr(context, 'لم تحدد أحداً، سنستخدم 4 حصص افتراضياً', 'Nobody selected, we will use 4 portions by default')
              : tr(context, 'الإجمالي: $total أفراد • حوالي $_servings حصة', 'Total: $total people • about $_servings portions'),
          textAlign: TextAlign.center,
          style: context.tt.bodyMedium?.copyWith(color: context.sem.accentText, fontWeight: FontWeight.w700),
        ),
      ),
      const SizedBox(height: Tk.s8),
      TextField(
        controller: _allergyCtrl,
        textInputAction: TextInputAction.next,
        decoration: _fieldDecoration(
          tr(context, 'حساسية (اختياري)', 'Allergies (optional)'),
          tr(context, 'مثال: فول سوداني، جمبري', 'e.g. peanuts, shrimp'),
          icon: LucideIcons.alertTriangle,
        ),
      ),
      const SizedBox(height: Tk.s12),
      TextField(
        controller: _dislikeCtrl,
        textInputAction: TextInputAction.done,
        decoration: _fieldDecoration(
          tr(context, 'أكل لا تفضّلونه (اختياري)', 'Foods you dislike (optional)'),
          tr(context, 'مثال: كبدة، سمك', 'e.g. liver, fish'),
          icon: Icons.thumb_down_alt_outlined,
        ),
      ),
      const SizedBox(height: 6),
      Text(
        tr(context, 'افصل بين الأصناف بفاصلة، ويمكنك تعديل كل ذلك لاحقاً من الإعدادات',
            'Separate items with commas; you can change all of this later in settings'),
        textAlign: TextAlign.center,
        style: context.tt.labelMedium?.copyWith(color: context.sem.mutedText),
      ),
    ]);
  }

  // Steps 4-6: quick tour.
  Widget _introPage(IconData icon, String title, String desc) => _pageBody([
        _hero(icon),
        const SizedBox(height: Tk.s32),
        _heading(title, desc),
      ]);

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final ds = DS.of(context);
    final avatarPath = ref.watch(settingsControllerProvider.select((s) => s.avatarPath));
    final last = _page == _pageCount - 1;

    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: true,
      body: AppBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(onPressed: _saving ? null : _finish, child: Text(l10n.skip)),
              ),
              Expanded(
                child: PageView(
                  controller: _controller,
                  onPageChanged: (i) {
                    FocusScope.of(context).unfocus();
                    setState(() {
                      _page = i;
                      if (i >= _householdPage) _visitedHousehold = true;
                    });
                  },
                  children: [
                    _profilePage(ds, avatarPath),
                    _budgetStep(l10n),
                    _householdStep(l10n),
                    _introPage(LucideIcons.wallet, l10n.onboardingTitle1, l10n.onboardingDesc1),
                    _introPage(LucideIcons.utensils, l10n.onboardingTitle2, l10n.onboardingDesc2),
                    _introPage(LucideIcons.shoppingBag, l10n.onboardingTitle3, l10n.onboardingDesc3),
                  ],
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _pageCount,
                  (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: _page == i ? 28 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _page == i ? Tk.accent : context.sem.softBorder,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(Tk.s24),
                child: Row(
                  children: [
                    if (_page > 0) ...[
                      OutlinedButton(
                        onPressed: _saving ? null : _back,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(58, 58),
                          padding: EdgeInsets.zero,
                          side: BorderSide(color: context.sem.mutedText, width: 1.2),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                        ),
                        child: Icon(Icons.arrow_back_rounded, color: context.sem.accentText),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: Tk.accent,
                          foregroundColor: Tk.onAccent,
                          minimumSize: const Size(64, 58),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                        ),
                        onPressed: _saving ? null : _next,
                        child: Text(last ? l10n.getStarted : l10n.next),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
