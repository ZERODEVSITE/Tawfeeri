import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:tawfeeri/app_theme.dart';
import 'package:tawfeeri/tokens.dart';

/// Visual building blocks for the TAWFEERI "liquid glass" design.
/// Design only: no data or business logic lives here.

bool _isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

/// Page background: deep blue-black (dark) or cool pearl (light) with two soft
/// light pools so the glass surfaces have something to refract.
class AppBackdrop extends StatelessWidget {
  const AppBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => _Backdrop(dark: _isDark(context), child: child);
}

class _Backdrop extends StatelessWidget {
  const _Backdrop({required this.dark, required this.child});
  final bool dark;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? Tk.bgDark : Tk.bgLight,
        gradient: RadialGradient(
          center: const Alignment(0.0, -1.05),
          radius: 1.25,
          colors: dark
              ? const [Color(0xFF16222C), Color(0xFF0A0F15), Color(0xFF06090D)]
              : const [Color(0xFFFFFFFF), Color(0xFFF1F4F8), Color(0xFFE4EAF0)],
          stops: const [0.0, 0.55, 1.0],
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0.9, 1.0),
            radius: 0.9,
            colors: dark
                ? const [Color(0x2216464C), Color(0x0016464C)]
                : const [Color(0x40B7DCE0), Color(0x00B7DCE0)],
          ),
        ),
        child: child,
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
        child: _Backdrop(dark: true, child: child),
      );
}

/// Picks the brand colour variant that reads well as text or an icon on the
/// current surface; every other colour passes through unchanged.
Color readableOn(BuildContext context, Color c) => c == Tk.accent ? context.sem.accentText : c;

/// Teal liquid-glass fill for hero banners (white text sits on top).
BoxDecoration tealGlassDecoration(double radius) => BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF2FA3AB), Tk.accent, Color(0xFF14595F)]),
      border: Border.all(color: const Color(0x80BFF3EE), width: 1.2),
      boxShadow: const [BoxShadow(color: Color(0x4D1B7A82), blurRadius: 22, offset: Offset(0, 10))],
    );

/// Translucent glass fill for small inline containers (chips, fields, rows).
Color glassFill(BuildContext context) => _isDark(context) ? const Color(0x1AFFFFFF) : const Color(0xB3FFFFFF);

/// Paints the bright rim of a glass surface: light on the top edge, fading to a
/// faint line at the bottom, like light catching a bevelled pane.
class _RimPainter extends CustomPainter {
  _RimPainter({required this.radius, required this.dark, this.tint, this.width = 1.3});
  final double radius;
  final bool dark;
  final Color? tint;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(width / 2);
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final top = tint != null ? tint!.withValues(alpha: dark ? 0.85 : 0.9) : (dark ? const Color(0x99FFFFFF) : const Color(0xFFFFFFFF));
    final bottom = tint != null
        ? tint!.withValues(alpha: dark ? 0.35 : 0.45)
        : (dark ? const Color(0x24FFFFFF) : const Color(0x66A9B6C4));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..shader = ui.Gradient.linear(rect.topLeft, rect.bottomRight, [top, bottom, top.withValues(alpha: top.a * 0.55)], [0.0, 0.55, 1.0]);
    canvas.drawRRect(rr, paint);
  }

  @override
  bool shouldRepaint(covariant _RimPainter o) => o.radius != radius || o.dark != dark || o.tint != tint || o.width != width;
}

/// Frosted-glass decoration shared by every surface.
BoxDecoration glassDecoration(BuildContext context, {double radius = 24, Color? tint, bool strong = false}) {
  final dark = _isDark(context);
  final base = dark
      ? [Color.fromARGB(strong ? 70 : 46, 255, 255, 255), Color.fromARGB(strong ? 26 : 14, 255, 255, 255)]
      : [Color.fromARGB(strong ? 255 : 230, 255, 255, 255), Color.fromARGB(strong ? 200 : 140, 255, 255, 255)];
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: tint == null
          ? base
          : [Color.alphaBlend(tint.withValues(alpha: dark ? 0.34 : 0.28), base[0]), Color.alphaBlend(tint.withValues(alpha: dark ? 0.12 : 0.10), base[1])],
    ),
    boxShadow: [
      BoxShadow(
        color: dark ? const Color(0x59000000) : const Color(0x1F3A4A5C),
        blurRadius: dark ? 26 : 28,
        offset: const Offset(0, 12),
      ),
    ],
  );
}

/// Glass card: frosted gradient fill, bright rim, soft drop shadow.
/// [glow] adds a teal rim; [tint] colours the glass (meal categories).
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.onTap,
    this.glow = false,
    this.padding = const EdgeInsets.all(Tk.s16),
    this.radius = 24,
    this.tint,
    this.blur = false,
  });
  final Widget child;
  final VoidCallback? onTap;
  final bool glow;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? tint;
  final bool blur;

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final br = BorderRadius.circular(radius);
    final rimTint = tint ?? (glow ? (dark ? Tk.accentOnDark : Tk.accent) : null);
    Widget inner = Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: br,
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
    if (blur) {
      inner = ClipRRect(borderRadius: br, child: BackdropFilter(filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18), child: inner));
    }
    return DecoratedBox(
      decoration: glassDecoration(context, radius: radius, tint: tint),
      child: CustomPaint(
        foregroundPainter: _RimPainter(radius: radius, dark: dark, tint: rimTint),
        child: inner,
      ),
    );
  }
}

/// A glass capsule bar (header, nav bar, page title bar) with real background blur.
class GlassBar extends StatelessWidget {
  const GlassBar({super.key, required this.child, this.height, this.radius = 32, this.padding = EdgeInsets.zero});
  final Widget child;
  final double? height;
  final double radius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final br = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: glassDecoration(context, radius: radius, strong: true),
      child: CustomPaint(
        foregroundPainter: _RimPainter(radius: radius, dark: dark),
        child: ClipRRect(
          borderRadius: br,
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            child: Container(height: height, padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

/// Round glass button / holder.
class GlassCircle extends StatelessWidget {
  const GlassCircle({super.key, required this.child, this.size = 46, this.onTap, this.tint});
  final Widget child;
  final double size;
  final VoidCallback? onTap;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    return DecoratedBox(
      decoration: glassDecoration(context, radius: size, tint: tint, strong: true).copyWith(
        boxShadow: [BoxShadow(color: dark ? const Color(0x40000000) : const Color(0x1A3A4A5C), blurRadius: 12, offset: const Offset(0, 5))],
      ),
      child: CustomPaint(
        foregroundPainter: _RimPainter(radius: size, dark: dark, tint: tint),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(width: size, height: size, child: Center(child: child)),
          ),
        ),
      ),
    );
  }
}

/// Small caption shown above card titles (e.g. "الميزانية الذكية").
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

/// Liquid progress tube: a glass channel, a glossy fill and a glass bead at the
/// end of the fill, as in the design.
class GlowBar extends StatelessWidget {
  const GlowBar({super.key, required this.value, this.color, this.height = 14, this.bead = true});
  final double value; // 0..1 filled
  final Color? color;
  final double height;
  final bool bead;

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final v = value.clamp(0.0, 1.0);
    final c = color;
    final knob = bead ? height * 1.7 : height;
    final fillTop = c ?? (dark ? const Color(0xE6FFFFFF) : const Color(0xFFFFFFFF));
    final fillBottom = c != null ? c.withValues(alpha: 0.65) : (dark ? const Color(0x66FFFFFF) : const Color(0xFFB9C4D0));
    return SizedBox(
      height: knob,
      child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth;
        final fillW = (w * v).clamp(0.0, w);
        final knobStart = (fillW - knob / 2).clamp(0.0, w - knob);
        final dir = Directionality.of(context);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.directional(
              textDirection: dir,
              start: 0,
              end: 0,
              top: (knob - height) / 2,
              height: height,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(height),
                  color: dark ? const Color(0x24FFFFFF) : const Color(0x33FFFFFF),
                  border: Border.all(color: dark ? const Color(0x40FFFFFF) : const Color(0xCCFFFFFF), width: 1),
                  boxShadow: [BoxShadow(color: dark ? const Color(0x66000000) : const Color(0x26536478), blurRadius: 6, offset: const Offset(0, 2))],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(height),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Container(
                      width: fillW,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(height),
                        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [fillTop, fillBottom]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (bead)
              Positioned.directional(
                textDirection: dir,
                start: knobStart,
                top: 0,
                width: knob,
                height: knob,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      center: const Alignment(-0.35, -0.4),
                      colors: dark
                          ? const [Color(0xFFFFFFFF), Color(0xFFC6D2DC), Color(0xFF7D8C9A)]
                          : const [Color(0xFFFFFFFF), Color(0xFFE3EAF1), Color(0xFFA9B7C5)],
                    ),
                    boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 6, offset: Offset(0, 2))],
                  ),
                ),
              ),
          ],
        );
      }),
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
    final dark = _isDark(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark ? const [Color(0x40FFFFFF), Color(0x0FFFFFFF)] : const [Color(0xFFFFFFFF), Color(0xB3E3EAF1)],
        ),
        border: Border.all(color: dark ? const Color(0x38FFFFFF) : const Color(0xFFFFFFFF), width: 1.2),
        boxShadow: [BoxShadow(color: dark ? const Color(0x40000000) : const Color(0x1A3A4A5C), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Icon(icon, size: size * 0.5, color: c),
    );
  }
}

/// Pill chip: glass when idle, tinted teal glass when [filled].
class GlassPill extends StatelessWidget {
  const GlassPill({super.key, required this.label, this.icon, this.onTap, this.filled = false});
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool filled;
  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final dark = _isDark(context);
    final fg = filled ? Colors.white : Theme.of(context).colorScheme.onSurface;
    final r = BorderRadius.circular(40);
    return DecoratedBox(
      decoration: filled
          ? BoxDecoration(
              borderRadius: r,
              gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF2A9AA3), Tk.accent]),
              boxShadow: const [BoxShadow(color: Color(0x401B7A82), blurRadius: 14, offset: Offset(0, 6))],
            )
          : glassDecoration(context, radius: 40, strong: true).copyWith(
              boxShadow: [BoxShadow(color: dark ? const Color(0x33000000) : const Color(0x143A4A5C), blurRadius: 10, offset: const Offset(0, 4))]),
      child: CustomPaint(
        foregroundPainter: _RimPainter(radius: 40, dark: dark, tint: filled ? const Color(0xFFBFF3EE) : null, width: 1.1),
        child: Material(
          type: MaterialType.transparency,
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
      decoration: BoxDecoration(
        color: _isDark(context) ? const Color(0x26FFFFFF) : const Color(0x33536478),
        borderRadius: BorderRadius.circular(radius),
      ),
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

/// Standard page: glass backdrop and a glass title capsule.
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
                child: GlassBar(
                  radius: 30,
                  padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 8, 8),
                  child: Row(
                    children: [
                      if (canBack) ...[
                        _BarButton(icon: Icons.arrow_back_ios_new_rounded, onTap: () => Navigator.of(context).maybePop()),
                        const SizedBox(width: 12),
                      ] else
                        const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w800, fontSize: 21, height: 1.3)),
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
  Widget build(BuildContext context) => GlassCircle(size: 46, onTap: onTap, child: Icon(icon, size: 19));
}

/// Round glass icon button for page-bar actions.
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
      child: GlassCircle(size: 46, onTap: onTap, child: Icon(icon, size: 22, color: color)),
    );
  }
}

/// Glass "add" button used on every list screen.
class GlowFab extends StatelessWidget {
  const GlowFab({super.key, required this.label, required this.onPressed, this.icon = Icons.add_rounded});
  final String label;
  final VoidCallback onPressed;
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(30);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF2A9AA3), Tk.accent]),
        boxShadow: const [BoxShadow(color: Color(0x661B7A82), blurRadius: 20, offset: Offset(0, 8))],
      ),
      child: CustomPaint(
        foregroundPainter: _RimPainter(radius: 30, dark: _isDark(context), tint: const Color(0xFFBFF3EE), width: 1.2),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: r,
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 24, color: Colors.white),
                  const SizedBox(width: 10),
                  Text(label, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.white)),
                ],
              ),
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

/// Status chip ("low stock", "expired", ...): tinted glass with a solid-colour outline.
class StatusTag extends StatelessWidget {
  const StatusTag({super.key, required this.label, required this.color});
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final c = readableOn(context, color);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: c.withValues(alpha: _isDark(context) ? 0.16 : 0.10),
        border: Border.all(color: c.withValues(alpha: 0.85), width: 1.2),
      ),
      child: Text(label, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: c, fontWeight: FontWeight.w800)),
    );
  }
}

/// Pill-style segmented control: a glass channel with a glass bead selector.
class GlassSegments<T> extends StatelessWidget {
  const GlassSegments({super.key, required this.items, required this.value, required this.onChanged});
  final List<({T value, String label})> items;
  final T value;
  final ValueChanged<T> onChanged;
  @override
  Widget build(BuildContext context) {
    final sem = Theme.of(context).extension<SemanticColors>()!;
    final tt = Theme.of(context).textTheme;
    final dark = _isDark(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: dark ? const Color(0x1AFFFFFF) : const Color(0x80FFFFFF),
        border: Border.all(color: dark ? const Color(0x33FFFFFF) : const Color(0xFFFFFFFF), width: 1.2),
      ),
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
                  gradient: sel
                      ? LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: dark ? const [Color(0x59FFFFFF), Color(0x1FFFFFFF)] : const [Color(0xFFFFFFFF), Color(0xFFE6ECF2)],
                        )
                      : null,
                  border: sel ? Border.all(color: dark ? const Color(0x59FFFFFF) : const Color(0xFFFFFFFF), width: 1) : null,
                  boxShadow: sel ? [BoxShadow(color: dark ? const Color(0x40000000) : const Color(0x203A4A5C), blurRadius: 8, offset: const Offset(0, 3))] : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  it.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: sel ? Theme.of(context).colorScheme.onSurface : sem.mutedText,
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
            GlassCircle(
              size: 88,
              child: Icon(icon, size: 42, color: sem.accentText),
            ),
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


// ─────────────────────────────────────────────────────────────────────────
// Brand header
// ─────────────────────────────────────────────────────────────────────────

/// The app logo (gold bowl with leaves).
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.height = 44});
  final double height;
  @override
  Widget build(BuildContext context) => Image.asset('assets/logo_mark_gold.png', height: height, fit: BoxFit.contain, semanticLabel: 'Tawfeeri');
}

/// Gregorian date for the header, e.g. "١٩ ديسمبر ٢٠٢٦" / "19 December 2026".
String gregorianDate(BuildContext context, [DateTime? now]) {
  final lang = Localizations.localeOf(context).languageCode;
  final d = DateFormat('d MMMM yyyy', lang).format(now ?? DateTime.now());
  if (lang != 'ar') return d;
  const west = '0123456789';
  const east = '٠١٢٣٤٥٦٧٨٩';
  return d.split('').map((ch) {
    final i = west.indexOf(ch);
    return i < 0 ? ch : east[i];
  }).join();
}

/// Top bar of the design: greeting + avatar on one side, date + bell on the
/// other, and the logo hanging from the centre in its own glass tab.
class AppHeader extends StatelessWidget {
  const AppHeader({
    super.key,
    required this.greeting,
    required this.name,
    required this.avatar,
    required this.onBell,
    this.unread = false,
    this.bellTooltip = '',
  });
  final String greeting, name;
  final Widget avatar;
  final VoidCallback onBell;
  final bool unread;
  final String bellTooltip;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final sem = context.sem;
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      height: 84,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Positioned.fill(
            bottom: 12,
            child: GlassBar(
              radius: 34,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  // Start side: bell + Gregorian date.
                  Expanded(
                    child: Row(
                      children: [
                        Tooltip(
                          message: bellTooltip,
                          child: GlassCircle(
                            size: 44,
                            onTap: onBell,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Icon(Icons.notifications_none_rounded, size: 23, color: cs.onSurface),
                                if (unread)
                                  PositionedDirectional(
                                    end: 1,
                                    top: 0,
                                    child: Container(
                                      width: 9,
                                      height: 9,
                                      decoration: BoxDecoration(color: sem.accentText, shape: BoxShape.circle, border: Border.all(color: cs.surface, width: 1.4)),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            gregorianDate(context),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: tt.labelLarge?.copyWith(color: cs.onSurface, fontWeight: FontWeight.w700, fontSize: 12.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 118),
                  // End side: greeting + avatar with online dot.
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Flexible(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(greeting, maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.labelMedium?.copyWith(color: sem.mutedText, fontSize: 12)),
                              Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800, fontSize: 14.5, height: 1.25)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            avatar,
                            PositionedDirectional(
                              end: 0,
                              bottom: 0,
                              child: Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(color: sem.success, shape: BoxShape.circle, border: Border.all(color: cs.surface, width: 2)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Centre tab: the logo, hanging below the bar.
          const Positioned(
            top: 0,
            child: SizedBox(
              width: 112,
              height: 84,
              child: GlassBar(
                radius: 30,
                child: Center(child: BrandLogo(height: 44)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
