import 'dart:math' as math;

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

  static const double _gap = Tk.s24;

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
                // 1. Greeting
                _Header(
                  eyebrow: _greeting(context),
                  title: userName.isEmpty ? l10n.homeGreeting : userName,
                  initial: userName.isEmpty ? null : userName.characters.first.toUpperCase(),
                  avatarPath: avatarPath,
                  onBell: () => context.push('/notifications'),
                  onScan: () => context.push('/invoice-scanner'),
                  bellTip: l10n.notificationsTitle,
                  scanTip: l10n.invoiceScannerTitle,
                ),
                const SizedBox(height: Tk.s20),

                // 2. Money
                budgetAsync.when(
                  loading: () => const SkeletonBlock(height: 190, glow: true),
                  error: (_, __) => EmptyStateCard(icon: LucideIcons.alertCircle, message: l10n.errorGeneric),
                  data: (sum) {
                    final active = sum.activeBudget;
                    final ratio = (active != null && active.amount.minor > 0)
                        ? (sum.spentInPeriod.minor / active.amount.minor).clamp(0.0, 1.0)
                        : 0.0;
                    final leftPct = ((1 - ratio) * 100).round();
                    final ringColor = sum.isExceeded ? context.sem.danger : (sum.isNearLimit ? context.sem.warning : Tk.accent);
                    return GlassCard(
                      glow: true,
                      radius: 28,
                      onTap: () => context.push('/budget'),
                      padding: const EdgeInsets.all(Tk.s20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    CardEyebrow(ds.smartBudget),
                                    const SizedBox(height: 2),
                                    Text(l10n.remainingBudget, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                                    const SizedBox(height: Tk.s12),
                                    if (active != null) ...[
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: AlignmentDirectional.centerStart,
                                        child: Text(
                                          formatMoney(sum.remaining, context),
                                          style: context.tt.displaySmall?.copyWith(
                                            fontWeight: FontWeight.w800,
                                            color: sum.isExceeded ? context.sem.danger : context.cs.onSurface,
                                            height: 1.05,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${ds.remainingOf} ${formatMoney(active.amount, context)}',
                                        style: context.tt.bodyMedium?.copyWith(color: context.sem.mutedText),
                                      ),
                                    ] else
                                      Text(l10n.noBudgetSet, style: context.tt.bodyMedium?.copyWith(color: context.sem.mutedText, height: 1.5)),
                                  ],
                                ),
                              ),
                              if (active != null) ...[
                                const SizedBox(width: Tk.s16),
                                _BudgetRing(value: 1 - ratio, color: ringColor, label: '$leftPct%', caption: ds.leftPct),
                              ],
                            ],
                          ),
                          if (active != null) ...[
                            if (sum.isExceeded || sum.isNearLimit) ...[
                              const SizedBox(height: Tk.s12),
                              StatusTag(
                                label: sum.isExceeded ? l10n.budgetExceededAlert : l10n.budgetNearAlert,
                                color: sum.isExceeded ? context.sem.danger : context.sem.warning,
                              ),
                            ],
                            const SizedBox(height: Tk.s16),
                            Container(height: 1, color: context.sem.softBorder),
                            const SizedBox(height: Tk.s12),
                            Row(
                              children: [
                                Expanded(child: _MiniStat(label: ds.expenses, value: formatMoney(sum.spentInPeriod, context))),
                                Container(width: 1, height: 36, color: context.sem.softBorder),
                                Expanded(child: _MiniStat(label: ds.savings, value: formatMoney(sum.remaining, context), padStart: true)),
                              ],
                            ),
                          ] else ...[
                            const SizedBox(height: Tk.s16),
                            GlassPill(label: l10n.setBudgetNow, icon: LucideIcons.wallet, filled: true, onTap: () => context.push('/budget')),
                          ],
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: Tk.s16),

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

                // 6. Smart chef
                _ChefHero(
                  eyebrow: ds.chefEyebrow,
                  title: ds.chefTitle,
                  subtitle: ds.chefSub,
                  cta: ds.chefCta,
                  onTap: () => context.push('/smart-cook'),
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

class _Header extends StatelessWidget {
  const _Header({
    required this.eyebrow,
    required this.title,
    required this.initial,
    required this.avatarPath,
    required this.onBell,
    required this.onScan,
    required this.bellTip,
    required this.scanTip,
  });
  final String eyebrow, title, bellTip, scanTip;
  final String? initial;
  final String avatarPath;
  final VoidCallback onBell, onScan;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ProfileAvatar(
          path: avatarPath,
          size: 52,
          initial: initial,
          fallback: Padding(padding: const EdgeInsets.all(10), child: Image.asset('assets/logo_mark_gold.png')),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(eyebrow, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: context.tt.labelLarge?.copyWith(color: context.sem.mutedText)),
              const SizedBox(height: 2),
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            ],
          ),
        ),
        _RoundIcon(icon: LucideIcons.scanLine, tooltip: scanTip, onTap: onScan),
        const SizedBox(width: 8),
        _RoundIcon(icon: LucideIcons.bell, tooltip: bellTip, onTap: onBell),
      ],
    );
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({required this.icon, required this.tooltip, required this.onTap});
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: context.cs.surface,
        shape: CircleBorder(side: BorderSide(color: context.sem.softBorder)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(width: 44, height: 44, child: Icon(icon, size: 22, color: context.cs.onSurface)),
        ),
      ),
    );
  }
}

/// Label above a figure, used in the budget card footer.
class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value, this.padStart = false});
  final String label, value;
  final bool padStart;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsetsDirectional.only(start: padStart ? Tk.s16 : 0, end: padStart ? 0 : Tk.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: context.tt.labelMedium?.copyWith(color: context.sem.mutedText)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(value, style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          ),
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

/// Single solid accent card with white text: the one strong call to action on
/// the screen. No gradient, no translucent layers.
class _ChefHero extends StatelessWidget {
  const _ChefHero({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.cta,
    required this.onTap,
  });
  final String eyebrow, title, subtitle, cta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Tk.accent,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Tk.s20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), color: Colors.white),
                    child: const Icon(LucideIcons.sparkles, size: 24, color: Tk.accent),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(eyebrow, style: context.tt.labelMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(title, style: context.tt.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w800, height: 1.2)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Tk.s12),
              Text(subtitle, style: context.tt.bodyMedium?.copyWith(color: Colors.white, height: 1.55)),
              const SizedBox(height: Tk.s16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onTap,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Tk.accent,
                    minimumSize: const Size(64, 52),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  ),
                  icon: const Icon(LucideIcons.chefHat, size: 20),
                  label: Text(cta),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Circular progress ring: neutral track + one solid arc.
class _BudgetRing extends StatelessWidget {
  const _BudgetRing({required this.value, required this.color, required this.label, required this.caption});
  final double value;
  final Color color;
  final String label, caption;
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 104,
      height: 104,
      child: CustomPaint(
        painter: _RingPainter(value: value.clamp(0.0, 1.0), color: color, track: context.sem.softBorder),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              Text(caption, style: context.tt.labelSmall?.copyWith(color: context.sem.mutedText)),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.value, required this.color, required this.track});
  final double value;
  final Color color, track;
  @override
  void paint(Canvas canvas, Size size) {
    const w = 10.0;
    final rect = Offset.zero & size;
    final r = Rect.fromCircle(center: rect.center, radius: (size.shortestSide - w) / 2);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(r, 0, math.pi * 2, false, base..color = track);
    if (value > 0) canvas.drawArc(r, -math.pi / 2, math.pi * 2 * value, false, base..color = color);
  }

  @override
  bool shouldRepaint(covariant _RingPainter o) => o.value != value || o.color != color || o.track != track;
}

List<Widget> _stagger(List<Widget> l) => [
      for (var i = 0; i < l.length; i++) Reveal(delayMs: (i * 55).clamp(0, 650), child: l[i]),
    ];

class _MiniSkeleton extends StatelessWidget {
  const _MiniSkeleton();
  @override
  Widget build(BuildContext context) => const Shimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBox(height: 14),
            SizedBox(height: 10),
            SkeletonBox(height: 12, width: 80),
            SizedBox(height: 10),
            SkeletonBox(height: 12, width: 110),
          ],
        ),
      );
}
