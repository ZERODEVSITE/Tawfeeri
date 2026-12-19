import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:tawfeeri/allergy_widgets.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:tawfeeri/profile_photo.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/models.dart';
import 'package:tawfeeri/common_widgets.dart';
import 'package:tawfeeri/design_kit.dart';
import 'package:tawfeeri/tr.dart';

/// Home screen (liquid glass), top to bottom:
///  1. Glass header: profile, logo lens, date and the scan / notification actions.
///  2. The money picture: a rippling water card with the budget slider.
///  3. Four one-tap actions.
///  4. AI meal generator with three suggested recipes.
///  5. Stock and shopping: shortages and kitchen stock health.
///  6. Today's meals, stock alerts, 7-day spending and shortcuts.
class HomeDashboardScreen extends ConsumerWidget {
  const HomeDashboardScreen({super.key});

  static const double _gap = Tk.s16;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final ds = DS.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final userName = ref.watch(settingsControllerProvider).userName.trim();
    final avatarPath = ref.watch(settingsControllerProvider.select((s) => s.avatarPath));
    final budgetAsync = ref.watch(budgetSummaryProvider);
    final membersAsync = ref.watch(householdMembersProvider);
    final planAsync = ref.watch(activeMealPlanProvider);
    final invAsync = ref.watch(inventoryListProvider);
    final chartAsync = ref.watch(dailySpendProvider);
    final recipesAsync = ref.watch(recipesProvider);
    final hasUnread = ref.watch(notificationsProvider).maybeWhen(data: (l) => l.any((n) => !n.isRead), orElse: () => false);
    final hasBudget = budgetAsync.valueOrNull?.activeBudget != null;

    final todayStr = DateTime.now().toIso8601String().substring(0, 10);
    final chevron = Directionality.of(context) == TextDirection.rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async => refreshAllData(ref),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(Tk.s12, Tk.s8, Tk.s12, Tk.s32),
            children: _stagger([
              // 1. Header
              _Header(
                greeting: _greeting(context),
                name: userName.isEmpty ? l10n.homeGreeting : userName,
                initial: userName.isEmpty ? null : userName.characters.first.toUpperCase(),
                avatarPath: avatarPath,
                dateLabel: _dateLabel(context),
                hasUnread: hasUnread,
                onBell: () => context.push('/notifications'),
                bellTip: l10n.notificationsTitle,
              ),
              const SizedBox(height: Tk.s12),

              // 2. Money
              budgetAsync.when(
                loading: () => const SkeletonBlock(height: 260, glow: true),
                error: (_, __) => EmptyStateCard(icon: LucideIcons.alertCircle, message: l10n.errorGeneric),
                data: (sum) {
                  final active = sum.activeBudget;
                  final ratio = (active != null && active.amount.minor > 0)
                      ? (sum.spentInPeriod.minor / active.amount.minor).clamp(0.0, 1.0)
                      : 0.0;
                  final usedPct = (ratio * 100).round();
                  final leftPct = 100 - usedPct;
                  final statusColor = sum.isExceeded ? context.sem.danger : (sum.isNearLimit ? context.sem.warning : context.sem.success);
                  final statusText = sum.isExceeded ? l10n.budgetExceededAlert : (sum.isNearLimit ? l10n.budgetNearAlert : ds.statusGood);
                  final barColor = sum.isExceeded ? context.sem.danger : (sum.isNearLimit ? context.sem.warning : null);
                  return LiquidCard(
                    onTap: () => context.push('/budget'),
                    amplitude: 4.2,
                    drips: const [0.18, 0.72],
                    beads: const [0.05, 0.43, 0.8],
                    padding: const EdgeInsets.fromLTRB(22, 26, 22, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(ds.foodBudgetTitle,
                            textAlign: TextAlign.center, style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Text(l10n.remainingBudget,
                            textAlign: TextAlign.center, style: context.tt.bodyMedium?.copyWith(color: context.sem.mutedText)),
                        const SizedBox(height: Tk.s16),
                        if (active != null) ...[
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              formatMoney(sum.remaining, context),
                              style: context.tt.displaySmall?.copyWith(
                                fontSize: 54,
                                fontWeight: FontWeight.w900,
                                color: sum.isExceeded ? context.sem.danger : context.cs.onSurface,
                                height: 1.05,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${ds.remainingOf} ${formatMoney(active.amount, context)}  •  ${ds.leftPct} ${_nd(context, leftPct)}%',
                            textAlign: TextAlign.center,
                            style: context.tt.bodyMedium?.copyWith(color: context.sem.mutedText),
                          ),
                          const SizedBox(height: Tk.s20),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Text('${_nd(context, usedPct)}% ${ds.consumed}',
                                style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                          ),
                          const SizedBox(height: 6),
                          GlowBar(value: ratio, ticks: true, height: 14, color: barColor),
                          const SizedBox(height: 6),
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: Text(
                              '${ds.remainingWord} ${formatMoney(sum.remaining, context)}  •  ${_nd(context, _daysLeft(active.period))} ${ds.dayWord}',
                              style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText),
                            ),
                          ),
                          const SizedBox(height: Tk.s16),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              GlassChip(
                                icon: sum.isExceeded || sum.isNearLimit ? LucideIcons.alertTriangle : Icons.check_rounded,
                                color: statusColor,
                                label: '${ds.statusLabel}: $statusText',
                              ),
                              GlassChip(label: '${ds.dailySpend}: ${formatMoney(sum.avgDailySpend, context)}'),
                            ],
                          ),
                        ] else ...[
                          Text(l10n.noBudgetSet,
                              textAlign: TextAlign.center, style: context.tt.bodyMedium?.copyWith(color: context.sem.mutedText, height: 1.5)),
                          const SizedBox(height: Tk.s16),
                          GlassPill(label: l10n.setBudgetNow, icon: LucideIcons.wallet, filled: true, onTap: () => context.push('/budget')),
                        ],
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: Tk.s12),

              // 3. One-tap actions
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 7),
                child: Row(
                  children: [
                    Expanded(
                      child: _QuickAction(
                        icon: hasBudget ? LucideIcons.plus : LucideIcons.wallet,
                        label: hasBudget ? tr(context, 'مصروف', 'Expense') : tr(context, 'ميزانية', 'Budget'),
                        onTap: () => hasBudget ? _showQuickExpenseDialog(context, ref) : context.push('/budget'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _QuickAction(
                        icon: LucideIcons.shoppingCart,
                        label: tr(context, 'التسوق', 'Shopping'),
                        onTap: () => context.go('/shopping'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _QuickAction(
                        icon: LucideIcons.scanLine,
                        label: tr(context, 'فاتورة', 'Receipt'),
                        onTap: () => context.push('/invoice-scanner'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _QuickAction(
                        icon: LucideIcons.bookOpen,
                        label: tr(context, 'وصفات', 'Recipes'),
                        onTap: () => context.push('/recipes'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Tk.s12),

              // 4. AI meals
              LiquidCard(
                seed: 2.1,
                amplitude: 3.8,
                drips: const [0.3, 0.84],
                beads: const [0.14, 0.52, 0.9],
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
                child: Column(
                  children: [
                    Text(ds.aiMealsTitle,
                        textAlign: TextAlign.center, style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(
                      invAsync.maybeWhen(
                        data: (l) => tr(context, 'عندك في المطبخ ${_nd(context, l.length)} صنف جاهز للطبخ', 'You have ${l.length} items ready to cook with'),
                        orElse: () => ds.chefSub,
                      ),
                      textAlign: TextAlign.center,
                      style: context.tt.bodyMedium?.copyWith(color: context.sem.mutedText),
                    ),
                    const SizedBox(height: Tk.s16),
                    GlassPill(label: ds.generateNow, icon: LucideIcons.sparkles, onTap: () => context.push('/smart-cook')),
                    const SizedBox(height: Tk.s16),
                    recipesAsync.maybeWhen(
                      data: (list) {
                        final top = list.take(3).toList();
                        if (top.isEmpty) return const SizedBox.shrink();
                        return IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (var i = 0; i < top.length; i++) ...[
                                if (i > 0) const SizedBox(width: 8),
                                Expanded(
                                  child: _RecipeTile(
                                    name: lang == 'ar' ? top[i].nameAr : top[i].nameEn,
                                    cost: '${ds.cost}: ${formatMoney(top[i].estimatedCost, context)}',
                                    time: '${_nd(context, top[i].totalMinutes)} ${l10n.minutesShort}',
                                    onTap: top[i].id != null ? () => context.push('/recipes/${top[i].id}') : () => context.push('/recipes'),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                      orElse: () => const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Tk.s12),

              // 5. Stock and shopping
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 7),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(ds.stockAndShopping,
                          textAlign: TextAlign.center, style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800, fontSize: 18)),
                    ),
                    const SizedBox(height: Tk.s8),
                    invAsync.when(
                      loading: () => const SkeletonBlock(height: 140),
                      error: (_, __) => const SizedBox.shrink(),
                      data: (items) {
                        final alerts = items.where((i) => i.isExpiringSoon() || i.isExpired() || i.isLowStock).toList();
                        final healthy = items.isEmpty ? 100 : (((items.length - alerts.length) / items.length) * 100).round();
                        return IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: GlassCard(
                                  radius: 24,
                                  onTap: () => context.go('/inventory'),
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(LucideIcons.checkCircle2, size: 20, color: context.sem.accentText),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(ds.shortagesTitle,
                                                maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        alerts.isEmpty ? ds.noShortages : '${_nd(context, alerts.length)} ${ds.itemsWord}',
                                        style: context.tt.titleMedium?.copyWith(
                                          fontWeight: FontWeight.w900,
                                          color: alerts.isEmpty ? context.sem.success : context.sem.accentText,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      for (final a in alerts.take(3))
                                        Text('•  ${a.name}',
                                            maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText)),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: WaterLevelCard(
                                  radius: 24,
                                  level: (healthy / 100).clamp(0.08, 0.9),
                                  onTap: () => context.go('/inventory'),
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(LucideIcons.package, size: 20, color: context.sem.accentText),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(ds.kitchenStock,
                                                maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Text('${_nd(context, healthy)}%',
                                          style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w900, color: context.sem.accentText)),
                                      const SizedBox(height: 8),
                                      GlowBar(value: healthy / 100, height: 7, color: healthy < 50 ? context.sem.warning : null),
                                      const SizedBox(height: 8),
                                      Text('${_nd(context, items.length)} ${ds.kitchenItems}',
                                          maxLines: 2, overflow: TextOverflow.ellipsis, style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText)),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: _gap),

              // 6. Today
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 7),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionHeader(title: ds.mealsTitle, actionLabel: l10n.all, onAction: () => context.go('/meals')),
                    const SizedBox(height: Tk.s8),
                planAsync.when(
                  loading: () => const SkeletonBlock(height: 96),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (data) {
                    final todayMeals = data.items.where((m) => m.day == todayStr).toList();
                    if (todayMeals.isEmpty) {
                      return GlassCard(
                        padding: const EdgeInsets.all(Tk.s16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const IconOrb(icon: LucideIcons.utensils, size: 44),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(ds.noMealsToday,
                                      style: context.tt.bodyMedium?.copyWith(color: context.sem.mutedText, height: 1.4)),
                                ),
                              ],
                            ),
                            const SizedBox(height: Tk.s16),
                            GlassPill(label: l10n.quickGeneratePlan, icon: LucideIcons.sparkles, filled: true, onTap: () => context.go('/meals')),
                          ],
                        ),
                      );
                    }
                    final shown = todayMeals.take(3).toList();
                    return GlassCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          for (var i = 0; i < shown.length; i++) ...[
                            if (i > 0) Container(height: 1, color: context.sem.softBorder),
                            _MealRow(
                              title: '${unsafeMeal(ref, shown[i]) ? (lang == 'ar' ? 'تنبيه: ' : 'Alert: ') : ''}${shown[i].displayTitle(lang)}',
                              subtitle: '${_mealTypeLabel(shown[i].mealType, l10n)} • ${formatMoney(shown[i].estCost, context)}',
                              cooked: shown[i].cooked,
                              chevron: chevron,
                              onTap: shown[i].recipeId != null
                                  ? () => context.push('/recipes/${shown[i].recipeId}')
                                  : () => context.go('/meals'),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
                    const SizedBox(height: _gap),

                    // 7. Needs attention
                invAsync.when(
                  loading: () => const SkeletonBlock(height: 96),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (items) {
                    final alerts = items.where((i) => i.isExpiringSoon() || i.isExpired() || i.isLowStock).toList();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SectionHeader(
                          title: alerts.isEmpty ? ds.alertsTitle : '${l10n.productAlerts} (${alerts.length})',
                          actionLabel: l10n.all,
                          onAction: () => context.go('/inventory'),
                        ),
                        const SizedBox(height: Tk.s8),
                        if (alerts.isEmpty)
                          GlassCard(
                            padding: const EdgeInsets.all(Tk.s16),
                            onTap: () => context.go('/inventory'),
                            child: Row(
                              children: [
                                IconOrb(icon: LucideIcons.checkCircle2, size: 44, color: context.sem.success),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(ds.allGood, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                                      const SizedBox(height: 2),
                                      Text(ds.allGoodSub, style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText, height: 1.4)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          GlassCard(
                            padding: EdgeInsets.zero,
                            child: Column(
                              children: [
                                for (var i = 0; i < alerts.take(4).length; i++) ...[
                                  if (i > 0) Container(height: 1, color: context.sem.softBorder),
                                  _StockRow(item: alerts[i], l10n: l10n, onTap: () => context.go('/inventory')),
                                ],
                              ],
                            ),
                          ),
                      ],
                    );
                  },
                ),
                    const SizedBox(height: _gap),

                    // 8. Spending trend
                    SectionHeader(title: ds.weekTitle, actionLabel: l10n.analyticsTitle, onAction: () => context.push('/budget')),
                    const SizedBox(height: Tk.s8),
                chartAsync.when(
                  loading: () => const SkeletonBlock(height: 200),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (points) {
                    final maxY = points.fold<double>(10, (m, p) => p.total.major > m ? p.total.major : m) * 1.2;
                    final weekTotal = points.fold<Money>(Money.zero, (a, p) => a + p.total);
                    return GlassCard(
                      padding: const EdgeInsets.fromLTRB(Tk.s16, Tk.s16, Tk.s16, Tk.s12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(ds.weekEyebrow, style: context.tt.labelMedium?.copyWith(color: context.sem.mutedText)),
                          const SizedBox(height: 2),
                          Text(formatMoney(weekTotal, context), style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                          const SizedBox(height: Tk.s16),
                          SizedBox(
                            height: 140,
                            child: BarChart(
                              BarChartData(
                                maxY: maxY,
                                borderData: FlBorderData(show: false),
                                gridData: const FlGridData(show: false),
                                barTouchData: BarTouchData(enabled: false),
                                titlesData: FlTitlesData(
                                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                  bottomTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      getTitlesWidget: (val, _) {
                                        final idx = val.toInt();
                                        if (idx < 0 || idx >= points.length) return const SizedBox.shrink();
                                        return Padding(
                                          padding: const EdgeInsets.only(top: 6),
                                          child: Text(points[idx].day.substring(8, 10),
                                              style: context.tt.labelSmall?.copyWith(color: context.sem.mutedText)),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                                barGroups: List.generate(
                                  points.length,
                                  (i) => BarChartGroupData(
                                    x: i,
                                    barRods: [
                                      BarChartRodData(
                                        toY: points[i].total.major,
                                        color: Tk.accent,
                                        width: 16,
                                        borderRadius: BorderRadius.circular(8),
                                        backDrawRodData: BackgroundBarChartRodData(
                                          show: true,
                                          toY: maxY,
                                          color: context.sem.softBorder,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                    const SizedBox(height: Tk.s16),

                // Summary shortcuts
                Row(
                  children: [
                    Expanded(
                      child: _ShortcutTile(
                        icon: LucideIcons.users,
                        title: l10n.householdCount,
                        value: membersAsync.maybeWhen(
                          data: (m) => l10n.membersCount(m.isEmpty ? 1 : m.length),
                          orElse: () => '...',
                        ),
                        onTap: () => context.push('/household'),
                      ),
                    ),
                    const SizedBox(width: Tk.s12),
                    Expanded(
                      child: _ShortcutTile(
                        icon: LucideIcons.package,
                        title: l10n.inventoryStatus,
                        value: invAsync.maybeWhen(
                          data: (list) => l10n.itemsCount(list.length),
                          orElse: () => '...',
                        ),
                        onTap: () => context.go('/inventory'),
                      ),
                    ),
                  ],
                ),
                  ],
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  static int _daysLeft(String period) {
    if (period == 'daily') return 1;
    if (period == 'weekly') return 7;
    final n = DateTime.now();
    return DateTime(n.year, n.month + 1, 0).day - n.day + 1;
  }

  static String _dateLabel(BuildContext context) {
    final n = DateTime.now();
    const ar = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
    const en = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return '${isAr ? ar[n.month - 1] : en[n.month - 1]} ${_nd(context, n.year)}';
  }

  static String _greeting(BuildContext context) {
    final h = DateTime.now().hour;
    if (h < 12) return tr(context, 'صباح الخير', 'Good morning');
    if (h < 18) return tr(context, 'نهارك سعيد', 'Good afternoon');
    return tr(context, 'مساء الخير', 'Good evening');
  }

  String _mealTypeLabel(String t, AppL10n l10n) => switch (t) {
        'breakfast' => l10n.mealBreakfast,
        'lunch' => l10n.mealLunch,
        'dinner' => l10n.mealDinner,
        _ => l10n.mealSnack,
      };

  Future<void> _showQuickExpenseDialog(BuildContext context, WidgetRef ref) async {
    final l10n = AppL10n.of(context);
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.addExpense),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: l10n.expenseAmount),
                validator: (v) => Money.tryParse(v ?? '') == null ? l10n.invalidNumber : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: noteCtrl,
                decoration: InputDecoration(labelText: l10n.expenseNote),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: Text(l10n.save),
          ),
        ],
      ),
    );

    if (ok == true) {
      final m = Money.tryParse(amountCtrl.text)!;
      if (m.minor > 0) {
        await ref.read(budgetRepoProvider).saveExpense(
              Expense(
                amount: m,
                categoryCode: 'groceries',
                spentAt: DateTime.now().toUtc().toIso8601String(),
                note: noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim(),
              ),
            );
        refreshAllData(ref);
      }
    }
  }
}

/// Western to Arabic-Indic digits when the app language is Arabic.
String _nd(BuildContext context, Object n) {
  final s = n.toString();
  if (Localizations.localeOf(context).languageCode != 'ar') return s;
  const a = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return s.replaceAllMapped(RegExp(r'[0-9]'), (m) => a[int.parse(m[0]!)]);
}

/// Water header: profile (start), brand lens (center), bell and date (end).
class _Header extends StatelessWidget {
  const _Header({
    required this.greeting,
    required this.name,
    required this.initial,
    required this.avatarPath,
    required this.dateLabel,
    required this.hasUnread,
    required this.onBell,
    required this.bellTip,
  });
  final String greeting, name, dateLabel, bellTip;
  final String? initial;
  final String avatarPath;
  final bool hasUnread;
  final VoidCallback onBell;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 100,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 14,
            child: LiquidCard(
              radius: 36,
              amplitude: 2.0,
              seed: 0.7,
              beads: const [0.9],
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: SizedBox(
                height: 56,
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              ProfileAvatar(
                                path: avatarPath,
                                size: 44,
                                initial: initial,
                                fallback: Padding(padding: const EdgeInsets.all(8), child: Image.asset('assets/logo_mark_gold.png')),
                              ),
                              PositionedDirectional(
                                end: -1,
                                bottom: -1,
                                child: Container(
                                  width: 13,
                                  height: 13,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: context.sem.success,
                                    border: Border.all(color: Colors.white, width: 1.8),
                                    boxShadow: [BoxShadow(color: context.sem.success.withValues(alpha: 0.6), blurRadius: 6)],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(greeting,
                                    maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tt.labelSmall?.copyWith(color: context.sem.mutedText)),
                                Text(name,
                                    maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 132),
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(dateLabel,
                                  maxLines: 2,
                                  textAlign: TextAlign.end,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.tt.labelSmall?.copyWith(color: context.sem.mutedText, fontWeight: FontWeight.w600, height: 1.3)),
                            ),
                            const SizedBox(width: 8),
                            _HeaderIcon(icon: LucideIcons.bell, tooltip: bellTip, onTap: onBell, dot: hasUnread),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Brand lens that sits in the middle of the bar like a drop of water.
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: Center(
              child: SizedBox(
                width: 142,
                child: LiquidCard(
                  radius: 34,
                  amplitude: 2.2,
                  seed: 2.4,
                  beads: const [0.3],
                  inset: 6,
                  padding: EdgeInsets.zero,
                  child: SizedBox(
                    height: 76,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset('assets/logo_mark_gold.png', height: 30, fit: BoxFit.contain),
                        const SizedBox(height: 3),
                        Text(
                          tr(context, 'توفيري', 'Tawfeeri'),
                          style: context.tt.titleSmall?.copyWith(
                            color: context.sem.accentText,
                            fontWeight: FontWeight.w900,
                            height: 1.1,
                            shadows: [Shadow(color: Tk.accent.withValues(alpha: 0.45), blurRadius: 10)],
                          ),
                        ),
                        Text(
                          tr(context, 'ميزانية ومطبخ زمان', 'Budget & kitchen'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.tt.labelSmall?.copyWith(color: context.sem.mutedText, fontSize: 9.5, height: 1.2),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderIcon extends StatelessWidget {
  const _HeaderIcon({required this.icon, required this.tooltip, required this.onTap, this.dot = false});
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool dot;
  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          BarAction(icon: icon, onTap: onTap, tooltip: tooltip),
          if (dot)
            PositionedDirectional(
              top: 4,
              end: 5,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.sem.danger,
                  border: Border.all(color: Colors.white, width: 1.4),
                  boxShadow: [BoxShadow(color: context.sem.danger.withValues(alpha: 0.6), blurRadius: 6)],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A suggested recipe inside the AI card.
class _RecipeTile extends StatelessWidget {
  const _RecipeTile({required this.name, required this.cost, required this.time, required this.onTap});
  final String name, cost, time;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: 20,
      onTap: onTap,
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LucideIcons.utensils, size: 18, color: context.sem.accentText),
          const SizedBox(height: 6),
          Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: context.tt.labelLarge?.copyWith(fontWeight: FontWeight.w800, height: 1.25)),
          const SizedBox(height: 4),
          Text(cost, maxLines: 2, overflow: TextOverflow.ellipsis, style: context.tt.labelSmall?.copyWith(color: context.sem.mutedText)),
          Text(time, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tt.labelSmall?.copyWith(color: context.sem.mutedText)),
        ],
      ),
    );
  }
}

/// Icon over a short label: one tap, no explanation needed.
class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: 22,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconOrb(icon: icon, size: 44),
          const SizedBox(height: 8),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
              style: context.tt.labelMedium?.copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

/// One stock problem: icon, name and amount on one side, status on the other.
class _StockRow extends StatelessWidget {
  const _StockRow({required this.item, required this.l10n, required this.onTap});
  final InventoryItem item;
  final AppL10n l10n;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final expired = item.isExpired();
    final soon = item.isExpiringSoon();
    final label = expired ? l10n.expired : (soon ? l10n.expiringSoon : l10n.lowStock);
    final color = expired ? context.sem.danger : (soon ? context.sem.warning : Tk.accent);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Tk.s16, vertical: 12),
        child: Row(
          children: [
            IconOrb(icon: LucideIcons.package, size: 40, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: context.tt.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text('${item.quantity} ${localizedUnit(item.unit, l10n)}',
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: context.tt.labelSmall?.copyWith(color: context.sem.mutedText)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            StatusTag(label: label, color: color),
          ],
        ),
      ),
    );
  }
}

/// One planned meal for today.
class _MealRow extends StatelessWidget {
  const _MealRow({
    required this.title,
    required this.subtitle,
    required this.cooked,
    required this.chevron,
    required this.onTap,
  });
  final String title, subtitle;
  final bool cooked;
  final IconData chevron;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Tk.s16, vertical: 12),
        child: Row(
          children: [
            IconOrb(
              icon: cooked ? LucideIcons.checkCircle2 : LucideIcons.utensils,
              size: 40,
              color: cooked ? context.sem.success : Tk.accent,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: context.tt.bodyMedium?.copyWith(fontWeight: FontWeight.w700, height: 1.25)),
                  const SizedBox(height: 3),
                  Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: context.tt.labelSmall?.copyWith(color: context.sem.mutedText)),
                ],
              ),
            ),
            Icon(chevron, size: 20, color: context.sem.mutedText),
          ],
        ),
      ),
    );
  }
}

class _ShortcutTile extends StatelessWidget {
  const _ShortcutTile({required this.icon, required this.title, required this.value, required this.onTap});
  final IconData icon;
  final String title, value;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: onTap,
      radius: 22,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          IconOrb(icon: icon, size: 40),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: context.tt.labelMedium?.copyWith(color: context.sem.mutedText)),
                const SizedBox(height: 2),
                Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

List<Widget> _stagger(List<Widget> l) => [
      for (var i = 0; i < l.length; i++) Reveal(delayMs: (i * 55).clamp(0, 650), child: l[i]),
    ];
