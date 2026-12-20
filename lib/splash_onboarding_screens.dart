import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:tawfeeri/app_theme.dart';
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

/// Intro: eight food-and-money icons sit on a ring, spin round it faster and
/// faster, then pull into the centre and collapse into one point. A petrol burst fires and
/// the logo (the bowl, then its two leaves) grows out of that point.
/// Exit: everything fades out and the app fades in.
class _SplashScreenState extends ConsumerState<SplashScreen> with TickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 5400));
  late final AnimationController _exit = AnimationController(vsync: this, duration: const Duration(milliseconds: 380));
  ui.Image? _img;
  bool _navigated = false;

  static const List<IconData> _icons = [
    Icons.restaurant_rounded,
    Icons.shopping_basket_rounded,
    Icons.savings_rounded,
    Icons.eco_rounded,
    Icons.soup_kitchen_rounded,
    Icons.egg_alt_rounded,
    Icons.receipt_long_rounded,
    Icons.local_grocery_store_rounded,
  ];
  late final List<TextPainter> _glyphs = [
    for (var i = 0; i < _icons.length; i++)
      TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(
          text: String.fromCharCode(_icons[i].codePoint),
          style: TextStyle(
            fontFamily: _icons[i].fontFamily,
            package: _icons[i].fontPackage,
            fontSize: 30,
            color: i.isEven ? Colors.white : Tk.accentOnDark,
          ),
        ),
      )..layout(),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await rootBundle.load('assets/splash_mark.png');
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final img = (await codec.getNextFrame()).image;
      if (!mounted) return;
      setState(() => _img = img);
    } catch (_) {
      // Without the image the screen still shows the title, then moves on.
    }
    if (!mounted) return;
    _ctrl.forward().whenComplete(() => Future.delayed(const Duration(milliseconds: 450), _navigate));
  }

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

  double _t(double a, double b, [Curve c = Curves.easeOut]) => Interval(a, b, curve: c).transform(_ctrl.value);

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final screenW = MediaQuery.sizeOf(context).width;
    // The app keeps its content in a centred column; the splash ignores that
    // and covers the full screen, and always uses dark system bars.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlayFor(Brightness.dark),
      child: Scaffold(
      backgroundColor: Tk.bgDark,
      body: OverflowBox(
        minWidth: screenW,
        maxWidth: screenW,
        child: SizedBox(
          width: screenW,
          child: LayoutBuilder(
          builder: (context, c) {
            final w = c.maxWidth, h = c.maxHeight;
            final logoW = math.min(w * 0.7, 290.0);
            final logoH = logoW * 309 / 512;
            final logoRect = Rect.fromLTWH((w - logoW) / 2, h * 0.5 - logoH * 0.5 - 30, logoW, logoH);
            return AppBackdropAlways(
              child: AnimatedBuilder(
                animation: Listenable.merge([_ctrl, _exit]),
                builder: (context, _) {
                  final ex = Curves.easeIn.transform(_exit.value);
                  final titleP = _t(0.72, 0.88, Curves.easeOutCubic);
                  final tagP = _t(0.78, 0.93);
                  final footP = _t(0.86, 1.0);
                  final out = (1 - ex).clamp(0.0, 1.0);
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      CustomPaint(
                        painter: _SplashPainter(img: _img, glyphs: _glyphs, rect: logoRect, t: _ctrl.value, ex: ex),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        top: logoRect.bottom + 34,
                        child: Opacity(
                          opacity: out,
                          child: Column(
                            children: [
                              Opacity(
                                opacity: titleP,
                                child: Transform.translate(
                                  offset: Offset(0, (1 - titleP) * 26),
                                  child: Text(
                                    l10n.appTitle,
                                    style: context.tt.headlineMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: (1 - titleP) * 10),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Container(
                                width: 96 * titleP,
                                height: 4,
                                decoration: BoxDecoration(color: Tk.accent, borderRadius: BorderRadius.circular(4)),
                              ),
                              const SizedBox(height: 12),
                              Opacity(
                                opacity: tagP,
                                child: Transform.translate(
                                  offset: Offset(0, (1 - tagP) * 14),
                                  child: Text(l10n.appTagline, style: context.tt.bodyMedium?.copyWith(color: Tk.accentOnDark, fontWeight: FontWeight.w700)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: SafeArea(
                          child: Opacity(
                            opacity: footP * out,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: Tk.s24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(l10n.poweredBy, style: context.tt.labelMedium?.copyWith(color: Tk.mutedDark)),
                                  const SizedBox(height: 4),
                                  Text(l10n.offlineBadge, style: context.tt.labelSmall?.copyWith(color: Tk.accentOnDark, fontWeight: FontWeight.w700)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            );
          },
        ),
        ),
      ),
      ),
    );
  }
}

class _SplashPainter extends CustomPainter {
  _SplashPainter({required this.img, required this.glyphs, required this.rect, required this.t, required this.ex});
  final ui.Image? img;
  final List<TextPainter> glyphs;
  final Rect rect;
  final double t, ex;

  /// Moment the icons collapse into one point (t-units).
  static const double _lock = 0.62;

  /// Where the leaves end and the bowl begins in splash_mark.png (309 px high).
  static const double _split = 88 / 309;

  /// Radius of the ring the icons travel on.
  double _ringR(Size size) => size.shortestSide * 0.34;

  /// How far the ring has collapsed at time [tt]: 0 = full ring, 1 = a point.
  double _collapse(double tt) => Curves.easeInCubic.transform(((tt - 0.46) / (_lock - 0.46)).clamp(0.0, 1.0));

  /// Position of icon [i] at time [tt]: an even ring that spins, then tightens into the centre.
  Offset _orbit(int i, double tt, Size size) {
    final u = ((tt - 0.02) / 0.6).clamp(0.0, 1.0);
    final spin = math.pi * 2 * (0.8 * u + 1.4 * u * u * u);
    final a = i * math.pi * 2 / glyphs.length + spin;
    final r = _ringR(size) * (1 - _collapse(tt));
    return rect.center + Offset(math.cos(a), math.sin(a)) * r;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final centre = rect.center;
    final petrol = Paint()..color = Tk.accent;

    // 1. Icons: pop onto a ring, spin round it, then pull into the centre.
    if (t < _lock) {
      final c = _collapse(t);
      // The point they are heading for.
      final pulse = 1 + 0.25 * math.sin(t * math.pi * 14);
      canvas.drawCircle(centre, (7 + 16 * c) * pulse, petrol);
      // Thin guide ring.
      final ringA = (((t - 0.02) / 0.08).clamp(0.0, 1.0)) * (1 - c);
      canvas.drawCircle(
        centre,
        _ringR(size) * (1 - c),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Tk.accent.withValues(alpha: 0.35 * ringA),
      );
      for (var i = 0; i < glyphs.length; i++) {
        final pa = ((t - 0.02 - i * 0.012) / 0.1).clamp(0.0, 1.0);
        if (pa <= 0) continue;
        // Fading trail behind the icon.
        for (var k = 8; k >= 1; k--) {
          final tk = t - k * 0.007;
          if (tk < 0.02) continue;
          canvas.drawCircle(_orbit(i, tk, size), 4.6 - k * 0.45, Paint()..color = Tk.accent.withValues(alpha: 0.5 * (1 - k / 9) * pa));
        }
        final pos = _orbit(i, t, size);
        final alpha = pa * (1 - ((c - 0.85) / 0.15).clamp(0.0, 1.0));
        final scale = (0.3 + 0.7 * Curves.easeOutBack.transform(pa)) * (1 - 0.55 * c);
        canvas.save();
        canvas.translate(pos.dx, pos.dy);
        canvas.scale(scale);
        canvas.drawCircle(Offset.zero, 29, Paint()..color = Tk.raisedDark.withValues(alpha: alpha));
        canvas.drawCircle(
          Offset.zero,
          29,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..color = Tk.accent.withValues(alpha: alpha),
        );
        final g = glyphs[i];
        if (alpha < 1) {
          canvas.saveLayer(Rect.fromCircle(center: Offset.zero, radius: 32), Paint()..color = Colors.white.withValues(alpha: alpha));
          g.paint(canvas, Offset(-g.width / 2, -g.height / 2));
          canvas.restore();
        } else {
          g.paint(canvas, Offset(-g.width / 2, -g.height / 2));
        }
        canvas.restore();
      }
    }

    // 2. Burst at the moment of collapse.
    final b = ((t - _lock) / 0.14).clamp(0.0, 1.0);
    if (b > 0 && b < 1) {
      final e = Curves.easeOutCubic.transform(b);
      canvas.drawCircle(centre, rect.width * 0.55 * e, Paint()..color = Tk.accent.withValues(alpha: 0.9 * (1 - e)));
    }
    for (var n = 0; n < 2; n++) {
      final k = ((t - (_lock + n * 0.04)) / 0.2).clamp(0.0, 1.0);
      if (k <= 0 || k >= 1) continue;
      final e = Curves.easeOutCubic.transform(k);
      canvas.drawCircle(
        centre,
        14 + size.longestSide * 0.6 * e,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5 * (1 - e) + 1
          ..color = (n == 0 ? Tk.accent : Colors.white).withValues(alpha: 0.9 * (1 - e)),
      );
    }

    // 3. The logo grows out of the burst: bowl first, then the two leaves.
    final image = img;
    if (image != null && t >= _lock - 0.02) {
      final iw = image.width.toDouble(), ih = image.height.toDouble();
      final qb = ((t - (_lock - 0.02)) / 0.14).clamp(0.0, 1.0);
      final ql = ((t - (_lock + 0.05)) / 0.14).clamp(0.0, 1.0);
      final bowlScale = 0.25 + 0.75 * Curves.easeOutBack.transform(qb);
      final leafScale = Curves.easeOutBack.transform(ql);
      final alpha = (1 - ex).clamp(0.0, 1.0);
      final bowlDst = Rect.fromLTRB(rect.left, rect.top + rect.height * _split, rect.right, rect.bottom);
      final leafDst = Rect.fromLTRB(rect.left, rect.top, rect.right, rect.top + rect.height * _split);
      final leafPivot = Offset(centre.dx, rect.top + rect.height * 0.2);

      // Bowl.
      canvas.save();
      canvas.translate(centre.dx, centre.dy);
      canvas.scale(bowlScale);
      canvas.translate(-centre.dx, -centre.dy);
      canvas.drawImageRect(
        image,
        Rect.fromLTRB(0, ih * _split, iw, ih),
        bowlDst,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..color = Colors.white.withValues(alpha: (qb * 2).clamp(0.0, 1.0) * alpha),
      );
      canvas.restore();
      // Leaves rise out of the bowl.
      if (ql > 0) {
        canvas.save();
        canvas.translate(leafPivot.dx, leafPivot.dy + (1 - ql) * rect.height * 0.3);
        canvas.scale(leafScale);
        canvas.translate(-leafPivot.dx, -leafPivot.dy);
        canvas.drawImageRect(
          image,
          Rect.fromLTRB(0, 0, iw, ih * _split),
          leafDst,
          Paint()
            ..filterQuality = FilterQuality.medium
            ..color = Colors.white.withValues(alpha: (ql * 3).clamp(0.0, 1.0) * alpha),
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SplashPainter old) => old.t != t || old.ex != ex || old.img != img || old.rect != rect;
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

  Widget _hero(IconData icon) => HeroBadge(
        size: 140,
        child: Icon(icon, size: 58),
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
        fillColor: context.sem.cardFill,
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
      AppSegments<String>(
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
      decoration: cardDecoration(context, radius: 24, glow: count > 0),
      child: Row(
        children: [
          IconBadge(icon: _groupIcons[group]!, size: 44),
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
