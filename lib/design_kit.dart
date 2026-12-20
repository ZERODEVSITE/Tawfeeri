import 'package:flutter/material.dart';
import 'package:tawfeeri/app_theme.dart';
import 'package:tawfeeri/tokens.dart';

/// Visual building blocks for the TAWFEERI flat design system.
/// Design only: no data or business logic lives here.
///
/// Rules: one solid colour per surface, no gradients, no blur, no glow.
/// Dark = coal black with white text. Light = soft grey-white with black text.
/// Petrol is the single action colour.

/// Global switch for entrance/loading animations (widget tests turn it off).
class AppMotion {
  AppMotion._();
  static bool enabled = true;
}

// ─────────────────────────────────────────────────────────────────────────
// Backdrop
// ─────────────────────────────────────────────────────────────────────────

/// App-wide chrome state shared between the splash screen and the root widget.
class AppChrome {
  AppChrome._();

  /// True while the splash is on screen. The root widget paints everything
  /// around the content column coal black during that time, in both themes,
  /// so the splash is never framed by light-theme margins.
  static final ValueNotifier<bool> splashActive = ValueNotifier<bool>(true);
}

/// Solid page background.
class AppBackdrop extends StatelessWidget {
  const AppBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(color: dark ? Tk.bgDark : Tk.bgLight, child: child);
  }
}

/// Same backdrop but always dark (splash screen).
class AppBackdropAlways extends StatelessWidget {
  const AppBackdropAlways({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Theme(
        data: AppTheme.dark(Localizations.localeOf(context)),
        child: ColoredBox(color: Tk.bgDark, child: child),
      );
}

/// Picks the brand colour variant that reads well as text or an icon on the
/// current surface; every other colour passes through unchanged.
Color readableOn(BuildContext context, Color c) => c == Tk.accent ? context.sem.accentText : c;

// ─────────────────────────────────────────────────────────────────────────
// Surfaces
// ─────────────────────────────────────────────────────────────────────────

BoxDecoration cardDecoration(BuildContext context, {double radius = 20, bool glow = false, bool strong = false}) {
  final sem = context.sem;
  final dark = Theme.of(context).brightness == Brightness.dark;
  return BoxDecoration(
    color: strong ? sem.raised : sem.cardFill,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: glow ? Tk.accent : sem.cardBorder, width: glow ? 2 : 1.2),
    boxShadow: dark ? null : [BoxShadow(color: sem.cardShadow, blurRadius: 12, offset: const Offset(0, 4))],
  );
}

/// Solid colour for sheets and dialogs.
Color sheetColor(BuildContext context) => Theme.of(context).brightness == Brightness.dark ? Tk.surfaceDark : Tk.surfaceLight;

/// Standard card: solid surface, 1px outline. Set [glow] to mark it as the
/// highlighted one (petrol outline).
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.glow = false,
    this.padding = const EdgeInsets.all(Tk.s16),
    this.radius = 20,
  });
  final Widget child;
  final VoidCallback? onTap;
  final bool glow;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: cardDecoration(context, radius: radius, glow: glow),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: br,
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// The big card of a screen (budget, profile, summaries): a thicker petrol
/// outline so it stands out from regular cards.
class HeroCard extends StatelessWidget {
  const HeroCard({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(22), this.radius = 28});
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return AppCard(glow: true, radius: radius, padding: padding, onTap: onTap, child: child);
  }
}

/// Small caption shown above card titles.
class CardEyebrow extends StatelessWidget {
  const CardEyebrow(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Text(
        text,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(color: context.sem.mutedText, fontWeight: FontWeight.w700),
      );
}

// ─────────────────────────────────────────────────────────────────────────
// Progress
// ─────────────────────────────────────────────────────────────────────────

/// Flat progress bar: grey track, solid fill (petrol unless [color] is given).
class AppProgress extends StatelessWidget {
  const AppProgress({super.key, required this.value, this.color, this.height = 12, this.ticks = false});
  final double value; // 0..1 filled
  final Color? color;
  final double height;
  final bool ticks;

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    final sem = context.sem;
    final fill = color ?? Tk.accent;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: v),
          duration: AppMotion.enabled ? const Duration(milliseconds: 700) : Duration.zero,
          curve: Curves.easeOutCubic,
          builder: (context, a, _) => Container(
            height: height,
            decoration: BoxDecoration(color: sem.raised, borderRadius: BorderRadius.circular(height), border: Border.all(color: sem.cardBorder)),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(height),
              child: FractionallySizedBox(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: a <= 0 ? 0.0 : a,
                child: DecoratedBox(decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(height))),
              ),
            ),
          ),
        ),
        if (ticks) ...[
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < 31; i++) Container(width: 1.4, height: i % 5 == 0 ? 9 : 5, color: sem.mutedText.withValues(alpha: 0.6)),
            ],
          ),
        ],
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Small components
// ─────────────────────────────────────────────────────────────────────────

/// Rounded-square icon holder with a solid fill.
class IconBadge extends StatelessWidget {
  const IconBadge({super.key, required this.icon, this.size = 48, this.color});
  final IconData icon;
  final double size;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final c = readableOn(context, color ?? Tk.accent);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: context.sem.raised, borderRadius: BorderRadius.circular(size * 0.32)),
      child: Icon(icon, size: size * 0.5, color: c),
    );
  }
}

/// Circular hero badge (onboarding pages): solid petrol with a white icon.
class HeroBadge extends StatelessWidget {
  const HeroBadge({super.key, this.size = 96, required this.child});
  final double size;
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(color: Tk.accent, shape: BoxShape.circle),
        alignment: Alignment.center,
        child: IconTheme(data: const IconThemeData(color: Colors.white), child: child),
      );
}

/// Small informational chip (status line, figures).
class AppChip extends StatelessWidget {
  const AppChip({super.key, required this.label, this.icon, this.color});
  final String label;
  final IconData? icon;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final sem = context.sem;
    final c = color ?? Theme.of(context).colorScheme.onSurface;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(color: sem.raised, borderRadius: BorderRadius.circular(14), border: Border.all(color: sem.cardBorder)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 16, color: color ?? sem.accentText), const SizedBox(width: 6)],
          Flexible(
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: c, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

/// Button/chip: solid petrol with white text when [filled], outlined otherwise.
class AppPill extends StatelessWidget {
  const AppPill({super.key, required this.label, this.icon, this.onTap, this.filled = false});
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool filled;
  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final sem = context.sem;
    final fg = filled ? Colors.white : Theme.of(context).colorScheme.onSurface;
    final r = BorderRadius.circular(14);
    return Material(
      color: filled ? Tk.accent : sem.cardFill,
      shape: RoundedRectangleBorder(borderRadius: r, side: BorderSide(color: filled ? Tk.accent : sem.cardBorder, width: 1.4)),
      child: InkWell(
        borderRadius: r,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 46),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Center(
              widthFactor: 1,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[Icon(icon, size: 18, color: fg), const SizedBox(width: 6)],
                  Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.labelLarge?.copyWith(color: fg, fontWeight: FontWeight.w800, height: 1.3))),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Bottom navigation
// ─────────────────────────────────────────────────────────────────────────

/// Solid bottom bar. The active destination gets a petrol pill behind its icon.
class AppNavBar extends StatelessWidget {
  const AppNavBar({super.key, required this.items, required this.index, required this.onTap});
  final List<({IconData icon, String label})> items;
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final sem = context.sem;
    final on = Theme.of(context).colorScheme.onSurface;
    return Container(
      height: 76,
      decoration: BoxDecoration(color: sem.cardFill, borderRadius: BorderRadius.circular(26), border: Border.all(color: sem.cardBorder, width: 1.2)),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: index == i,
                label: items[i].label,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onTap(i),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: AppMotion.enabled ? const Duration(milliseconds: 220) : Duration.zero,
                        curve: Curves.easeOut,
                        width: index == i ? 58 : 40,
                        height: 34,
                        decoration: BoxDecoration(color: index == i ? Tk.accent : Colors.transparent, borderRadius: BorderRadius.circular(17)),
                        child: Icon(items[i].icon, size: 23, color: index == i ? Colors.white : sem.mutedText),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        items[i].label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: index == i ? on : sem.mutedText, fontWeight: index == i ? FontWeight.w800 : FontWeight.w500, fontSize: 11.5, height: 1.3),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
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

  // Home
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
    return AppCard(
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
      child: AppCard(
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
class AppPage extends StatelessWidget {
  const AppPage({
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
    return _RoundButton(onTap: onTap, child: Icon(icon, size: 20));
  }
}

/// 46dp rounded-square button used for every bar action.
class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.child, required this.onTap});
  final Widget child;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final sem = context.sem;
    final r = BorderRadius.circular(14);
    return Material(
      color: sem.cardFill,
      shape: RoundedRectangleBorder(borderRadius: r, side: BorderSide(color: sem.cardBorder, width: 1.2)),
      child: InkWell(borderRadius: r, onTap: onTap, child: SizedBox(width: 46, height: 46, child: Center(child: child))),
    );
  }
}

/// Icon button for page-bar actions.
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
      child: _RoundButton(onTap: onTap, child: Icon(icon, size: 22, color: color)),
    );
  }
}

/// Solid petrol "add" button used on every list screen.
class AppFab extends StatelessWidget {
  const AppFab({super.key, required this.label, required this.onPressed, this.icon = Icons.add_rounded});
  final String label;
  final VoidCallback onPressed;
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(18);
    return Material(
      color: Tk.accent,
      borderRadius: r,
      child: InkWell(
        borderRadius: r,
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56, minWidth: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: Colors.white, size: 24),
                const SizedBox(width: 8),
                Text(label, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Row card used by every list (inventory, stores, products, ...).
class AppTile extends StatelessWidget {
  const AppTile({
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
    return AppCard(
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

/// Segmented control replacing SegmentedButton.
class AppSegments<T> extends StatelessWidget {
  const AppSegments({super.key, required this.items, required this.value, required this.onChanged});
  final List<({T value, String label})> items;
  final T value;
  final ValueChanged<T> onChanged;
  @override
  Widget build(BuildContext context) {
    final sem = context.sem;
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: sem.raised, borderRadius: BorderRadius.circular(18), border: Border.all(color: sem.cardBorder)),
      child: Row(
        children: items.map((it) {
          final sel = it.value == value;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(it.value),
              child: AnimatedContainer(
                duration: AppMotion.enabled ? const Duration(milliseconds: 200) : Duration.zero,
                curve: Curves.easeOut,
                padding: const EdgeInsets.symmetric(vertical: 13),
                decoration: BoxDecoration(color: sel ? Tk.accent : Colors.transparent, borderRadius: BorderRadius.circular(14)),
                alignment: Alignment.center,
                child: Text(
                  it.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.labelLarge?.copyWith(fontWeight: FontWeight.w800, color: sel ? Colors.white : sem.mutedText),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Search field.
class AppSearch extends StatelessWidget {
  const AppSearch({super.key, required this.hint, required this.onChanged});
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
class AppEmpty extends StatelessWidget {
  const AppEmpty({super.key, required this.icon, required this.message, this.actionLabel, this.onAction});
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
            IconBadge(icon: icon, size: 92),
            const SizedBox(height: Tk.s12),
            Text(message, textAlign: TextAlign.center, style: tt.bodyLarge?.copyWith(color: sem.mutedText, height: 1.5, fontWeight: FontWeight.w600)),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: Tk.s12),
              AppPill(label: actionLabel!, icon: Icons.add_rounded, filled: true, onTap: onAction),
            ],
          ],
        ),
      ),
    );
  }
}

/// Section heading with an optional trailing action.
class AppSection extends StatelessWidget {
  const AppSection(this.title, {super.key, this.padding = const EdgeInsets.fromLTRB(4, 8, 4, 8)});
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
/// [AppTile]; the icon sits on top, the text below, actions at the end.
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
    return AppCard(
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
