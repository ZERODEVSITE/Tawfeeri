import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:flutter/material.dart';
import 'package:tawfeeri/allergy_widgets.dart';
import 'package:tawfeeri/recommendation_engine.dart';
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
import 'package:tawfeeri/budget_repository.dart';
import 'package:tawfeeri/design_kit.dart';
import 'package:tawfeeri/tr.dart';

/// Recipes that the current kitchen stock can (mostly) cover, allergy-safe.
final homeSuggestionsProvider = FutureProvider<List<ScoredRecipe>>((ref) async {
  final recipes = await ref.watch(recipesProvider.future);
  final inv = await ref.watch(inventoryListProvider.future);
  final checker = await ref.watch(allergyCheckerProvider.future);
  return ref.watch(recommendationEngineProvider).suggestFromAvailable(
        recipes: recipes.where(checker.isSafe).toList(),
        availableItems: inv,
        householdServings: 4,
      );
});

/// Home screen layout, top to bottom, in the order a person needs it:
///  1. Greeting and the two top actions (scan, notifications).
///  2. The money picture: how much is left this period.
///  3. Four one-tap actions for the things people do daily.
///  4. Today: meals planned for today.
///  5. Needs attention: low, expiring and expired stock.
///  6. Smart chef: one clear call to action.
///  7. Last 7 days spending, then two summary shortcuts.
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
    final suggestionsAsync = ref.watch(homeSuggestionsProvider);
    final shoppingAsync = ref.watch(activeShoppingListProvider);
    final hasBudget = budgetAsync.valueOrNull?.activeBudget != null;

    final todayStr = DateTime.now().toIso8601String().substring(0, 10);
    final chevron = Directionality.of(context) == TextDirection.rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppBackdrop(
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () async => refreshAllData(ref),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(Tk.s16, Tk.s12, Tk.s16, Tk.s32),
              children: _stagger([
                // 1. Header: greeting, logo tab, Gregorian date, bell
                AppHeader(
                  greeting: _greeting(context),
                  name: userName.isEmpty ? l10n.homeGreeting : userName,
                  bellTooltip: l10n.notificationsTitle,
                  unread: (ref.watch(notificationsProvider).valueOrNull ?? const <AppNotification>[]).any((n) => !n.isRead),
                  onBell: () => context.push('/notifications'),
                  avatar: ProfileAvatar(
                    path: avatarPath,
                    size: 46,
                    initial: userName.isEmpty ? null : userName.characters.first.toUpperCase(),
                    fallback: Padding(padding: const EdgeInsets.all(8), child: Image.asset('assets/logo_mark_gold.png')),
                  ),
                ),
                const SizedBox(height: Tk.s16),

                // 2. Current food budget
                _SectionTitle(tr(context, 'ميزانية الأكل الحالية', 'Current food budget')),
                budgetAsync.when(
                  loading: () => const SkeletonBlock(height: 250, glow: true),
                  error: (_, __) => EmptyStateCard(icon: LucideIcons.alertCircle, message: l10n.errorGeneric),
                  data: (sum) => _BudgetCard(sum: sum, onTap: () => context.push('/budget')),
                ),
                const SizedBox(height: Tk.s20),

                // 3. Meal generator
                _SectionTitle(tr(context, 'توليد الوجبات بالذكاء الاصطناعي', 'AI meal generation')),
                suggestionsAsync.when(
                  loading: () => const SkeletonBlock(height: 260),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (list) => _GeneratorCard(suggestions: list),
                ),
                const SizedBox(height: Tk.s20),

                // 4. Inventory and purchases
                _SectionTitle(tr(context, 'المخزون والمشتريات', 'Inventory & purchases')),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _InventoryCard(items: invAsync.valueOrNull)),
                      const SizedBox(width: 12),
                      Expanded(child: _ShortagesCard(shopping: shoppingAsync.valueOrNull)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _TodaySuggestion(
                  planned: planAsync.valueOrNull?.items.where((m) => m.day == todayStr && !m.cooked).toList() ?? const <MealPlanItem>[],
                  suggestions: suggestionsAsync.valueOrNull ?? const <ScoredRecipe>[],
                ),
                const SizedBox(height: Tk.s20),

                // 3. One-tap actions
                Row(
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
                const SizedBox(height: _gap),

                // 4. Today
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

                // 5. Needs attention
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

                // 7. Spending trend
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
              ]),
            ),
          ),
        ),
      ),
    );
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

String _num(BuildContext context, num v) =>
    NumberFormat('#,##0', Localizations.localeOf(context).languageCode).format(v);

String _qty(double q) => q == q.roundToDouble() ? q.toInt().toString() : q.toStringAsFixed(1);

int _daysLeft(Budget b) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final start = DateTime.tryParse(b.startDate) ?? today;
  var end = b.endDate == null ? null : DateTime.tryParse(b.endDate!);
  end ??= switch (b.period) {
    'daily' => start.add(const Duration(days: 1)),
    'weekly' => start.add(const Duration(days: 7)),
    _ => DateTime(start.year, start.month + 1, start.day),
  };
  final d = DateTime(end.year, end.month, end.day).difference(today).inDays;
  return d < 0 ? 0 : d;
}

/// Bold heading above each block of the home screen.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
        child: Semantics(
          header: true,
          child: Text(text, style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800, fontSize: 19, height: 1.3)),
        ),
      );
}

/// Small glass capsule used for status facts ("Status: safe", "Daily spend: 75").
class _FactChip extends StatelessWidget {
  const _FactChip({required this.label, required this.value, this.icon, this.color});
  final String label, value;
  final IconData? icon;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final c = color ?? context.cs.onSurface;
    return DecoratedBox(
      decoration: glassDecoration(context, radius: 22).copyWith(boxShadow: const []),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: 16, color: c), const SizedBox(width: 6)],
            Text('$label: ', style: context.tt.labelMedium?.copyWith(color: context.sem.mutedText, fontWeight: FontWeight.w600)),
            Text(value, style: context.tt.labelMedium?.copyWith(color: c, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }
}

/// Remaining budget: big figure, savings pill, liquid progress tube and two facts.
class _BudgetCard extends StatelessWidget {
  const _BudgetCard({required this.sum, required this.onTap});
  final BudgetSummary sum;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final active = sum.activeBudget;
    if (active == null) {
      return GlassCard(
        glow: true,
        radius: 28,
        onTap: onTap,
        padding: const EdgeInsets.all(Tk.s20),
        child: Column(
          children: [
            Text(l10n.noBudgetSet, textAlign: TextAlign.center, style: context.tt.bodyMedium?.copyWith(color: context.sem.mutedText, height: 1.5)),
            const SizedBox(height: Tk.s16),
            GlassPill(label: l10n.setBudgetNow, icon: LucideIcons.wallet, filled: true, onTap: onTap),
          ],
        ),
      );
    }
    final total = active.amount.minor;
    final spentRatio = total > 0 ? (sum.spentInPeriod.minor / total).clamp(0.0, 1.0) : 0.0;
    final usedPct = (spentRatio * 100).round();
    final savePct = 100 - usedPct;
    final days = _daysLeft(active);
    final periodWord = switch (active.period) {
      'daily' => tr(context, 'لليوم', 'today'),
      'weekly' => tr(context, 'للأسبوع', 'this week'),
      _ => tr(context, 'للشهر', 'this month'),
    };
    final barColor = sum.isExceeded ? context.sem.danger : (sum.isNearLimit ? context.sem.warning : null);
    final statusColor = sum.isExceeded ? context.sem.danger : (sum.isNearLimit ? context.sem.warning : context.sem.success);
    final statusText = sum.isExceeded
        ? tr(context, 'تجاوزت الميزانية', 'Over budget')
        : (sum.isNearLimit ? tr(context, 'قريب من الحد', 'Near the limit') : tr(context, 'ممتاز وآمن', 'Great and safe'));
    final statusIcon = sum.isExceeded || sum.isNearLimit ? LucideIcons.alertCircle : LucideIcons.checkCircle2;

    return GlassCard(
      glow: true,
      radius: 30,
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(Tk.s16, Tk.s20, Tk.s16, Tk.s16),
      child: Column(
        children: [
          Text(
            tr(context, 'الميزانية المتبقية $periodWord', 'Budget left $periodWord'),
            style: context.tt.bodyMedium?.copyWith(color: context.sem.mutedText, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              formatMoney(sum.remaining, context),
              style: context.tt.displaySmall?.copyWith(
                fontSize: 48,
                fontWeight: FontWeight.w900,
                height: 1.1,
                color: sum.isExceeded ? context.sem.danger : context.cs.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 10),
          DecoratedBox(
            decoration: glassDecoration(context, radius: 22).copyWith(boxShadow: const []),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              child: Text.rich(
                TextSpan(
                  style: context.tt.labelLarge?.copyWith(color: context.sem.mutedText, fontWeight: FontWeight.w600),
                  children: [
                    TextSpan(text: '${tr(context, 'من أصل', 'of')} ${formatMoney(active.amount, context)}  •  '),
                    TextSpan(
                      text: '${tr(context, 'توفير', 'saved')} ${_num(context, savePct)}٪',
                      style: TextStyle(color: context.cs.onSurface, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: Tk.s20),
          GlowBar(value: spentRatio, height: 12, color: barColor),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('${_num(context, usedPct)}٪ ${tr(context, 'مستهلك', 'used')}',
                  style: context.tt.labelLarge?.copyWith(fontWeight: FontWeight.w800)),
              const Spacer(),
              Flexible(
                child: Text(
                  '${tr(context, 'باقي', 'Left')} ${formatMoney(sum.remaining, context)}  •  ${_num(context, days)} ${tr(context, 'يوم', 'days')}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.tt.labelLarge?.copyWith(color: context.sem.mutedText, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: Tk.s16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              _FactChip(label: tr(context, 'الوضع', 'Status'), value: statusText, icon: statusIcon, color: statusColor),
              _FactChip(label: tr(context, 'المصروف اليومي', 'Daily spend'), value: formatMoney(sum.avgDailySpend, context)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Smart meal generator: how many meals the kitchen can cover, one big button
/// and the three most economical matches.
class _GeneratorCard extends StatelessWidget {
  const _GeneratorCard({required this.suggestions});
  final List<ScoredRecipe> suggestions;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final full = suggestions.where((s) => s.missingIngredients.isEmpty).length;
    final count = full > 0 ? full : suggestions.length;
    final top = [...suggestions.take(12)]..sort((a, b) => a.scaledCost.minor.compareTo(b.scaledCost.minor));
    final picks = top.take(3).toList();
    const tints = [Tk.tintGreen, Tk.tintTeal, Tk.tintAmber];
    const icons = [LucideIcons.utensils, LucideIcons.chefHat, LucideIcons.sparkles];

    return GlassCard(
      radius: 30,
      padding: const EdgeInsets.fromLTRB(Tk.s16, Tk.s20, Tk.s16, Tk.s16),
      child: Column(
        children: [
          Text(tr(context, 'مولّد الوجبات الذكي', 'Smart meal generator'),
              style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w800, fontSize: 20)),
          const SizedBox(height: 4),
          Text(
            count > 0
                ? tr(context, 'عندك في المطبخ مكونات تكفي لـ ${_num(context, count)} وجبة', 'Your kitchen has enough for ${_num(context, count)} meals')
                : tr(context, 'أضف مكونات لمخزونك لنقترح عليك وجبات', 'Add ingredients to your stock to get meal ideas'),
            textAlign: TextAlign.center,
            style: context.tt.bodyMedium?.copyWith(color: context.sem.mutedText),
          ),
          const SizedBox(height: Tk.s16),
          GlassCard(
            radius: 40,
            onTap: () => context.push('/smart-cook'),
            padding: const EdgeInsets.symmetric(vertical: 17, horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(tr(context, 'توليد وجبة اقتصادية الآن', 'Generate a budget meal now'),
                    style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(width: 8),
                Icon(LucideIcons.sparkles, size: 22, color: context.sem.accentText),
              ],
            ),
          ),
          if (picks.isNotEmpty) ...[
            const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < picks.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: GlassCard(
                        radius: 20,
                        tint: tints[i],
                        padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                        onTap: picks[i].recipe.id == null ? null : () => context.push('/recipes/${picks[i].recipe.id}'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(icons[i], size: 20, color: context.cs.onSurface),
                            const SizedBox(height: 6),
                            Text(picks[i].recipe.localizedName(lang),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: context.tt.labelLarge?.copyWith(fontWeight: FontWeight.w800, height: 1.3)),
                            const Spacer(),
                            const SizedBox(height: 6),
                            Text('${tr(context, 'تكلفة', 'Cost')}: ${formatMoney(picks[i].scaledCost, context)}',
                                maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tt.labelSmall?.copyWith(color: context.sem.mutedText)),
                            Text(
                              '${tr(context, 'متوفرة', 'In stock')} ${_num(context, picks[i].totalIngredients == 0 ? 0 : (picks[i].availableCount * 100 / picks[i].totalIngredients).round())}٪',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.tt.labelSmall?.copyWith(color: context.sem.mutedText),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Kitchen stock health with a liquid wave line.
class _InventoryCard extends StatelessWidget {
  const _InventoryCard({required this.items});
  final List<InventoryItem>? items;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final list = items ?? const <InventoryItem>[];
    final bad = list.where((i) => i.isExpired() || i.isExpiringSoon() || i.isLowStock).length;
    final pct = list.isEmpty ? 0 : ((list.length - bad) * 100 / list.length).round();
    final sample = list.take(3).map((i) => '${i.name}: ${_qty(i.quantity)} ${localizedUnit(i.unit, l10n)}').join('  •  ');
    return GlassCard(
      radius: 24,
      onTap: () => context.go('/inventory'),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${tr(context, 'مخزون المطبخ', 'Kitchen stock')} (${_num(context, pct)}٪)',
              maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          SizedBox(
            height: 34,
            width: double.infinity,
            child: CustomPaint(
              painter: _WavePainter(
                level: pct / 100,
                color: context.sem.accentText,
                track: context.sem.softBorder,
                rtl: Directionality.of(context) == TextDirection.rtl,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            list.isEmpty ? tr(context, 'لا توجد عناصر بعد', 'No items yet') : sample,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText, height: 1.45),
          ),
        ],
      ),
    );
  }
}

/// Pending shopping items with an estimate and a bought-progress tube.
class _ShortagesCard extends StatelessWidget {
  const _ShortagesCard({required this.shopping});
  final ({ShoppingList? list, List<ShoppingListItem> items})? shopping;

  @override
  Widget build(BuildContext context) {
    final all = shopping?.items ?? const <ShoppingListItem>[];
    final pending = all.where((i) => !i.isBought).toList();
    final est = pending.fold<Money>(Money.zero, (a, i) => a + i.estPrice);
    final boughtRatio = all.isEmpty ? 0.0 : (all.length - pending.length) / all.length;
    final names = pending.take(4).map((i) => i.name).join('، ');
    return GlassCard(
      radius: 24,
      onTap: () => context.go('/shopping'),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            pending.isEmpty
                ? tr(context, 'نواقص المشتريات', 'Shopping needs')
                : '${tr(context, 'نواقص المشتريات', 'Shopping needs')} (${_num(context, pending.length)} ${tr(context, 'مواد', 'items')})',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          SizedBox(height: 34, child: Align(alignment: Alignment.center, child: GlowBar(value: boughtRatio, height: 8))),
          const SizedBox(height: 6),
          Text(
            pending.isEmpty
                ? tr(context, 'لا توجد نواقص حالياً', 'Nothing missing right now')
                : '${tr(context, 'التقدير', 'Estimate')}: ${formatMoney(est, context)}  •  $names',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText, height: 1.45),
          ),
        ],
      ),
    );
  }
}

/// One-line glass strip: today's planned meal, or the best suggestion.
class _TodaySuggestion extends StatelessWidget {
  const _TodaySuggestion({required this.planned, required this.suggestions});
  final List<MealPlanItem> planned;
  final List<ScoredRecipe> suggestions;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    String label, name, cost, extra = '';
    VoidCallback onTap;
    if (planned.isNotEmpty) {
      final m = planned.first;
      label = tr(context, 'وجبة اليوم', "Today's meal");
      name = m.displayTitle(lang);
      cost = formatMoney(m.estCost, context);
      onTap = m.recipeId != null ? () => context.push('/recipes/${m.recipeId}') : () => context.go('/meals');
    } else if (suggestions.isNotEmpty) {
      final r = suggestions.first;
      label = tr(context, 'اقتراح وجبة اليوم', "Today's suggestion");
      name = r.recipe.localizedName(lang);
      cost = formatMoney(r.scaledCost, context);
      if (r.extraCost.minor > 0) extra = '  •  ${tr(context, 'تحتاج شراء', 'To buy')} ${formatMoney(r.extraCost, context)}';
      onTap = r.recipe.id != null ? () => context.push('/recipes/${r.recipe.id}') : () => context.push('/smart-cook');
    } else {
      return const SizedBox.shrink();
    }
    return GlassCard(
      radius: 22,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Text.rich(
        TextSpan(
          style: context.tt.bodyMedium?.copyWith(height: 1.5),
          children: [
            TextSpan(text: '$label: ', style: const TextStyle(fontWeight: FontWeight.w800)),
            TextSpan(text: '$name  •  ${tr(context, 'التكلفة', 'Cost')}: $cost$extra', style: TextStyle(color: context.sem.mutedText)),
          ],
        ),
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// Liquid wave line: the filled part (level) is drawn in the brand colour.
class _WavePainter extends CustomPainter {
  _WavePainter({required this.level, required this.color, required this.track, required this.rtl});
  final double level;
  final Color color, track;
  final bool rtl;

  Path _wave(Size size, double phase) {
    final path = Path();
    final mid = size.height / 2;
    for (double x = 0; x <= size.width; x += 2) {
      final y = mid + math.sin((x / size.width) * math.pi * 3 + phase) * (size.height * 0.28);
      x == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (rtl) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.2;
    canvas.drawPath(_wave(size, 0.6), base..color = track.withValues(alpha: 0.5));
    canvas.drawPath(_wave(size, 0), base..color = track);
    final w = size.width * level.clamp(0.0, 1.0);
    if (w > 0) {
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(0, 0, w, size.height));
      canvas.drawPath(_wave(size, 0), base..color = color);
      canvas.restore();
      final y = size.height / 2 + math.sin((w / size.width) * math.pi * 3) * (size.height * 0.28);
      canvas.drawCircle(Offset(w, y), 6, Paint()..color = color);
      canvas.drawCircle(Offset(w - 1.5, y - 1.5), 2, Paint()..color = const Color(0xCCFFFFFF));
    }
  }

  @override
  bool shouldRepaint(covariant _WavePainter o) => o.level != level || o.color != color || o.track != track || o.rtl != rtl;
}

List<Widget> _stagger(List<Widget> l) => [
      for (var i = 0; i < l.length; i++) Reveal(delayMs: (i * 55).clamp(0, 650), child: l[i]),
    ];
