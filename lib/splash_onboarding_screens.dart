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

  // Logo aspect (assets/splash_mark.png is 512x309).
  static const double _logoW = 250;
  static const double _logoH = _logoW * 309 / 512;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 3000));
    _exit = AnimationController(vsync: this, duration: const Duration(milliseconds: 750));
    _ctrl.forward().whenComplete(() {
      Future.delayed(const Duration(milliseconds: 300), _navigate);
    });
  }

  /// Plays the exit "portal" so the animation flows into the next screen,
  /// then navigates.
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

  double _t(double begin, double end, [Curve curve = Curves.easeOut]) =>
      Interval(begin, end, curve: curve).transform(_ctrl.value);

  /// The mark is "poured" into existence: a faint empty vessel is filled from
  /// the bottom by a rising, rippling water surface that reveals the gold logo.
  Widget _logo() {
    final fill = _t(0.26, 0.82, Curves.easeInOutCubic);
    final settle = _t(0.80, 0.98, Curves.easeOutBack);
    final phase = _ctrl.value * math.pi * 10;
    final logo = Image.asset('assets/splash_mark.png', width: _logoW, height: _logoH, fit: BoxFit.contain);
    return Transform.scale(
      scale: 0.96 + 0.04 * settle.clamp(0.0, 1.2),
      child: SizedBox(
        width: _logoW,
        height: _logoH,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Empty vessel (ghost of the logo).
            Opacity(opacity: 0.16, child: logo),
            // Water-filled logo.
            ClipPath(clipper: _WaterClipper(level: fill, phase: phase), child: logo),
          ],
        ),
      ),
    );
  }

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
        child: Stack(
          children: [
            Positioned.fill(child: _splashBody(l10n)),
            // Water pouring from the top of the screen into the logo.
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _ctrl,
                  builder: (_, __) => CustomPaint(painter: _PourPainter(_ctrl.value)),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _exit,
                  builder: (_, __) => CustomPaint(painter: _PortalPainter(Curves.easeInOutCubic.transform(_exit.value))),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _splashBody(AppL10n l10n) {
    return Builder(
      builder: (context) => AppBackdropAlways(
          child: SafeArea(
            child: AnimatedBuilder(
              animation: Listenable.merge([_ctrl, _exit]),
              builder: (context, _) {
                final titleP = _t(0.62, 0.86);
                final tagP = _t(0.76, 0.96);
                final footP = _t(0.86, 1.0);
                final ex = Curves.easeIn.transform(_exit.value);
                return Opacity(
                  opacity: (1 - ex).clamp(0.0, 1.0),
                  child: Transform.scale(
                    scale: 1 + 0.35 * ex,
                    child: Stack(
                  children: [
                    Align(
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 320,
                            height: 260,
                            child: Stack(
                              alignment: Alignment.center,
                              clipBehavior: Clip.none,
                              children: [
                                _logo(),
                              ],
                            ),
                          ),
                          const SizedBox(height: Tk.s20),
                          Opacity(
                            opacity: titleP,
                            child: Transform.translate(
                              offset: Offset(0, (1 - titleP) * 18),
                              child: Text(
                                l10n.appTitle,
                                style: context.tt.headlineMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: (1 - titleP) * 6,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: Tk.s8),
                          Opacity(
                            opacity: tagP,
                            child: Transform.translate(
                              offset: Offset(0, (1 - tagP) * 12),
                              child: Text(l10n.appTagline, style: context.tt.bodyMedium?.copyWith(color: context.sem.accentText)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Align(
                      alignment: Alignment.bottomCenter,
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
                  ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
    );
  }
}

/// Expanding dark disc with a mint rim that wipes the splash away.
class _PortalPainter extends CustomPainter {
  _PortalPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    final c = size.center(Offset.zero);
    final maxR = (size.height > size.width ? size.height : size.width) * 0.95;
    final r = maxR * t;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = Tk.accent.withValues(alpha: 0.5 * (1 - t))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10,
    );
    canvas.drawCircle(c, r, Paint()..color = Tk.bgDark);
  }

  @override
  bool shouldRepaint(covariant _PortalPainter old) => old.t != t;
}

/// Clips a child to the region below a gently moving water surface.
class _WaterClipper extends CustomClipper<Path> {
  const _WaterClipper({required this.level, required this.phase});
  final double level; // 0 empty .. 1 full
  final double phase;

  @override
  Path getClip(Size size) {
    final path = Path();
    if (level <= 0) return path;
    final amp = level >= 1 ? 0.0 : 5.0 * math.sin(level * math.pi).clamp(0.2, 1.0);
    final y0 = size.height * (1 - level) + (level >= 1 ? -2 : 0);
    path.moveTo(0, size.height);
    path.lineTo(0, y0);
    const steps = 36;
    for (var i = 0; i <= steps; i++) {
      final x = size.width * i / steps;
      final y = y0 + math.sin(i / steps * math.pi * 4 + phase) * amp + math.sin(i / steps * math.pi * 9 - phase * 1.3) * amp * 0.35;
      path.lineTo(x, y);
    }
    path.lineTo(size.width, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant _WaterClipper old) => old.level != level || old.phase != phase;
}

/// A stream of liquid glass that falls from the top edge to the logo, splashes
/// with ripples while the logo fills, then drains away.
class _PourPainter extends CustomPainter {
  _PourPainter(this.t);
  final double t; // 0..1 splash progress

  static const double _start = 0.04, _land = 0.26, _drain = 0.74, _gone = 0.86;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final impactY = size.height * 0.5 - 70;
    final land = ((t - _start) / (_land - _start)).clamp(0.0, 1.0);
    final headY = impactY * Curves.easeInQuad.transform(land);
    final drain = ((t - _drain) / (_gone - _drain)).clamp(0.0, 1.0);
    final tailY = impactY * Curves.easeInQuad.transform(drain);
    if (t < _start || tailY >= impactY - 1) return;

    final ph = t * math.pi * 24;
    double xAt(double y) => cx + math.sin(y * 0.035 + ph) * 3.2;
    final taper = 1 - 0.35 * (1 - land);
    double wAt(double y) => (9.5 + 2.2 * math.sin(y * 0.05 - ph * 1.4)) * taper;

    // Stream body.
    final left = <Offset>[];
    final right = <Offset>[];
    const step = 8.0;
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
    body.arcToPoint(Offset(right.last.dx, right.last.dy), radius: Radius.circular(hw), clockwise: false);
    for (final p in right.reversed.skip(1)) {
      body.lineTo(p.dx, p.dy);
    }
    body.close();
    final bounds = Rect.fromLTRB(cx - 30, tailY, cx + 30, headY + hw);
    canvas.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0x66FFFFFF), Color(0x1FFFFFFF), Color(0x55FFFFFF)],
          stops: [0, 0.5, 1],
        ).createShader(bounds),
    );
    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0xB3FFFFFF),
    );
    // Specular streak.
    final streak = Path()..moveTo(xAt(tailY) - wAt(tailY) * 0.35, tailY);
    for (var y = tailY; y <= headY; y += step) {
      streak.lineTo(xAt(y) - wAt(y) * 0.35, y);
    }
    canvas.drawPath(
      streak,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xCCFFFFFF),
    );

    // Droplets shaken off the stream.
    for (var i = 0; i < 7; i++) {
      final k = (t * 3.2 + i * 0.173) % 1.0;
      final y = tailY + (headY - tailY) * k;
      final side = i.isEven ? -1.0 : 1.0;
      final off = side * (wAt(y) + 6 + k * 12 + (i % 3) * 3);
      final r = 1.8 + (i % 3) * 0.9;
      final c = Offset(xAt(y) + off, y);
      canvas.drawCircle(c, r, Paint()..color = const Color(0x40FFFFFF));
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = const Color(0xCCFFFFFF),
      );
    }

    // Impact: ripples and a crown of droplets while the stream is touching.
    if (land >= 1) {
      final fade = (1 - drain).clamp(0.0, 1.0);
      for (var k = 0; k < 3; k++) {
        final p = ((t * 5.5) + k / 3) % 1.0;
        final rect = Rect.fromCenter(center: Offset(cx, impactY), width: 40 + 170 * p, height: 12 + 40 * p);
        canvas.drawOval(
          rect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2 * (1 - p) + 0.4
            ..color = Colors.white.withValues(alpha: 0.75 * (1 - p) * fade),
        );
      }
      for (var i = 0; i < 9; i++) {
        final p = ((t * 4.0) + i * 0.111) % 1.0;
        final dir = (i / 8) * math.pi - math.pi; // upward fan
        final dist = 12 + 46 * p;
        final pos = Offset(cx + math.cos(dir) * dist * 1.3, impactY + math.sin(dir) * dist + 60 * p * p);
        final r = (1 - p) * 3.2 + 0.4;
        canvas.drawCircle(pos, r, Paint()..color = Colors.white.withValues(alpha: 0.85 * (1 - p) * fade));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PourPainter old) => old.t != t;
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
