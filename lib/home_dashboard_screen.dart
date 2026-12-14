import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/models.dart';
import 'package:tawfeeri/common_widgets.dart';
import 'package:tawfeeri/design_kit.dart';

class HomeDashboardScreen extends ConsumerWidget {
  const HomeDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final ds = DS.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final userName = ref.watch(settingsControllerProvider).userName.trim();
    final budgetAsync = ref.watch(budgetSummaryProvider);
    final membersAsync = ref.watch(householdMembersProvider);
    final planAsync = ref.watch(activeMealPlanProvider);
    final invAsync = ref.watch(inventoryListProvider);
    final chartAsync = ref.watch(dailySpendProvider);

    final todayStr = DateTime.now().toIso8601String().substring(0, 10);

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
                _Header(
                  title: userName.isEmpty ? l10n.homeGreeting : '${ds.hello}، $userName',
                  subtitle: l10n.homeSubtitle,
                  initial: userName.isEmpty ? null : userName.characters.first.toUpperCase(),
                  onBell: () => context.push('/notifications'),
                  onScan: () => context.push('/invoice-scanner'),
                  bellTip: l10n.notificationsTitle,
                  scanTip: l10n.invoiceScannerTitle,
                ),
                const SizedBox(height: Tk.s20),

                // ───────── Smart budget (hero) ─────────
                budgetAsync.when(
                  loading: () => const SkeletonBlock(height: 200, glow: true),
                  error: (_, __) => EmptyStateCard(icon: LucideIcons.alertCircle, message: l10n.errorGeneric),
                  data: (sum) {
                    final active = sum.activeBudget;
                    final ratio = (active != null && active.amount.minor > 0)
                        ? (sum.spentInPeriod.minor / active.amount.minor).clamp(0.0, 1.0)
                        : 0.0;
                    final leftPct = ((1 - ratio) * 100).round();
                    final barColor = sum.isExceeded ? context.sem.danger : (sum.isNearLimit ? context.sem.warning : Tk.mint);
                    return GlassCard(
                      glow: true,
                      onTap: () => context.push('/budget'),
                      padding: const EdgeInsets.fromLTRB(Tk.s20, Tk.s20, Tk.s20, Tk.s16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CardEyebrow(ds.smartBudget),
                          const SizedBox(height: 4),
                          Text(l10n.remainingBudget, style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                          if (active != null) ...[
                            const SizedBox(height: Tk.s8),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: AlignmentDirectional.centerStart,
                                    child: Text(
                                      formatMoney(sum.remaining, context),
                                      style: context.tt.displaySmall?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: sum.isExceeded ? context.sem.danger : Tk.mint,
                                        height: 1.1,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Text(
                                    '${ds.remainingOf} ${formatMoney(active.amount, context)}',
                                    style: context.tt.bodyMedium?.copyWith(color: context.sem.mutedText),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: Tk.s16),
                            GlowBar(value: 1 - ratio, color: barColor),
                            const SizedBox(height: 8),
                            Text(
                              '$leftPct% ${ds.leftPct}',
                              style: context.tt.labelMedium?.copyWith(color: barColor, fontWeight: FontWeight.w700),
                            ),
                            if (sum.isExceeded || sum.isNearLimit) ...[
                              const SizedBox(height: 6),
                              Text(
                                sum.isExceeded ? l10n.budgetExceededAlert : l10n.budgetNearAlert,
                                style: context.tt.labelMedium?.copyWith(
                                  color: sum.isExceeded ? context.sem.danger : context.sem.warning,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            const SizedBox(height: Tk.s16),
                            _StatLine(label: ds.expenses, value: formatMoney(sum.spentInPeriod, context), dot: context.sem.mutedText),
                            const SizedBox(height: 6),
                            _StatLine(label: ds.savings, value: formatMoney(sum.remaining, context), dot: Tk.mint),
                          ] else ...[
                            const SizedBox(height: Tk.s8),
                            Text(l10n.noBudgetSet, style: context.tt.bodyMedium?.copyWith(color: context.sem.mutedText)),
                          ],
                          const SizedBox(height: Tk.s16),
                          if (active != null)
                            GlassPill(label: ds.addExpense, icon: LucideIcons.plus, onTap: () => _showQuickExpenseDialog(context, ref))
                          else
                            GlassPill(label: l10n.setBudgetNow, icon: LucideIcons.wallet, filled: true, onTap: () => context.push('/budget')),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: Tk.s16),

                // ───────── Stock alerts + Today's meals ─────────
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: GlassCard(
                          onTap: () => context.go('/inventory'),
                          padding: const EdgeInsets.all(Tk.s16),
                          child: invAsync.maybeWhen(
                            data: (items) {
                              final alerts = items.where((i) => i.isExpiringSoon() || i.isExpired() || i.isLowStock).toList();
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CardEyebrow(ds.stockEyebrow),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Icon(alerts.isEmpty ? LucideIcons.checkCircle2 : LucideIcons.alertTriangle,
                                          size: 20, color: alerts.isEmpty ? Tk.mint : context.sem.gold),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          alerts.isEmpty ? ds.allGood : l10n.productAlerts,
                                          style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: Tk.s12),
                                  if (alerts.isEmpty)
                                    Text(ds.allGoodSub, style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText))
                                  else
                                    ...alerts.take(3).map((item) => _StockRow(item: item, l10n: l10n)),
                                  const Spacer(),
                                  const SizedBox(height: 8),
                                  GlassPill(label: l10n.all, icon: LucideIcons.package, onTap: () => context.go('/inventory')),
                                ],
                              );
                            },
                            orElse: () => const _MiniSkeleton(),
                          ),
                        ),
                      ),
                      const SizedBox(width: Tk.s12),
                      Expanded(
                        child: GlassCard(
                          onTap: () => context.go('/meals'),
                          padding: const EdgeInsets.all(Tk.s16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CardEyebrow(ds.mealsEyebrow),
                              const SizedBox(height: 8),
                              Text(ds.mealsTitle, style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                              const SizedBox(height: Tk.s12),
                              planAsync.when(
                                loading: () => const _MiniSkeleton(),
                                error: (_, __) => const SizedBox.shrink(),
                                data: (data) {
                                  final todayMeals = data.items.where((m) => m.day == todayStr).toList();
                                  if (todayMeals.isEmpty) {
                                    return Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(ds.noMealsToday, style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText)),
                                        const SizedBox(height: Tk.s12),
                                        GlassPill(label: l10n.quickGeneratePlan, icon: LucideIcons.sparkles, filled: true, onTap: () => context.go('/meals')),
                                      ],
                                    );
                                  }
                                  return Column(
                                    children: todayMeals
                                        .take(2)
                                        .map((m) => _MealTile(
                                              title: m.displayTitle(lang),
                                              subtitle: '${_mealTypeLabel(m.mealType, l10n)} • ${formatMoney(m.estCost, context)}',
                                              cooked: m.cooked,
                                              onTap: m.recipeId != null ? () => context.push('/recipes/${m.recipeId}') : () => context.go('/meals'),
                                            ))
                                        .toList(),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Tk.s16),

                // ───────── Quick shortcuts ─────────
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
                const SizedBox(height: Tk.s20),

                // ───────── Smart chef (big hero) ─────────
                _ChefHero(
                  eyebrow: ds.chefEyebrow,
                  title: ds.chefTitle,
                  subtitle: ds.chefSub,
                  cta: ds.chefCta,
                  chips: [ds.chipStock, ds.chipBudget, ds.chipFamily],
                  onTap: () => context.push('/smart-cook'),
                ),
                const SizedBox(height: Tk.s20),

                // ───────── Spending trend ─────────
                SectionHeader(title: ds.weekTitle, actionLabel: l10n.analyticsTitle, onAction: () => context.push('/budget')),
                const SizedBox(height: 8),
                chartAsync.when(
                  loading: () => const SkeletonBlock(height: 170),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (points) {
                    final maxY = points.fold<double>(10, (m, p) => p.total.major > m ? p.total.major : m) * 1.2;
                    return GlassCard(
                      padding: const EdgeInsets.fromLTRB(Tk.s16, Tk.s20, Tk.s16, Tk.s12),
                      child: SizedBox(
                        height: 170,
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
                                    gradient: LinearGradient(
                                      begin: Alignment.bottomCenter,
                                      end: Alignment.topCenter,
                                      colors: [Tk.teal.withValues(alpha: 0.75), Tk.mint],
                                    ),
                                    width: 16,
                                    borderRadius: BorderRadius.circular(8),
                                    backDrawRodData: BackgroundBarChartRodData(
                                      show: true,
                                      toY: maxY,
                                      color: Colors.white.withValues(alpha: 0.05),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ]),
            ),
          ),
        ),
      ),
    );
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
    required this.title,
    required this.subtitle,
    required this.initial,
    required this.onBell,
    required this.onScan,
    required this.bellTip,
    required this.scanTip,
  });
  final String title, subtitle, bellTip, scanTip;
  final String? initial;
  final VoidCallback onBell, onScan;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(colors: [Tk.mint, Tk.teal], begin: Alignment.topLeft, end: Alignment.bottomRight),
            boxShadow: [BoxShadow(color: Tk.mint.withValues(alpha: 0.35), blurRadius: 18, spreadRadius: -2)],
          ),
          padding: const EdgeInsets.all(2.5),
          child: Container(
            decoration: const BoxDecoration(shape: BoxShape.circle, color: Tk.glassFill),
            alignment: Alignment.center,
            child: initial == null
                ? Padding(padding: const EdgeInsets.all(10), child: Image.asset('assets/logo_mark_gold.png'))
                : Text(initial!, style: context.tt.titleLarge?.copyWith(color: Tk.mint, fontWeight: FontWeight.w800)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText)),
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
        color: Colors.white.withValues(alpha: 0.06),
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

class _StatLine extends StatelessWidget {
  const _StatLine({required this.label, required this.value, required this.dot});
  final String label, value;
  final Color dot;
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Text(label, style: context.tt.bodyMedium?.copyWith(color: context.sem.mutedText)),
        const Spacer(),
        Text(value, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
      ],
    );
  }
}

class _StockRow extends StatelessWidget {
  const _StockRow({required this.item, required this.l10n});
  final InventoryItem item;
  final AppL10n l10n;
  @override
  Widget build(BuildContext context) {
    final expired = item.isExpired();
    final soon = item.isExpiringSoon();
    final label = expired ? l10n.expired : (soon ? l10n.expiringSoon : l10n.lowStock);
    final color = expired ? context.sem.danger : (soon ? context.sem.warning : Tk.mint);
    final th = item.lowThreshold;
    final showBar = !expired && !soon && th != null && th > 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: context.tt.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text('$label • ${item.quantity} ${localizedUnit(item.unit, l10n)}',
              maxLines: 1, overflow: TextOverflow.ellipsis,
              style: context.tt.labelSmall?.copyWith(color: color)),
          if (showBar) ...[
            const SizedBox(height: 5),
            GlowBar(value: (item.quantity / (th * 2)).clamp(0.05, 1.0), color: color, height: 6),
          ],
        ],
      ),
    );
  }
}

class _MealTile extends StatelessWidget {
  const _MealTile({required this.title, required this.subtitle, required this.cooked, required this.onTap});
  final String title, subtitle;
  final bool cooked;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(Tk.r16),
        child: InkWell(
          borderRadius: BorderRadius.circular(Tk.r16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Tk.r16),
              border: Border.all(color: context.sem.softBorder),
            ),
            child: Row(
              children: [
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
                const SizedBox(width: 6),
                Icon(cooked ? LucideIcons.checkCircle2 : LucideIcons.utensils, size: 20, color: Tk.mint),
              ],
            ),
          ),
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
      radius: 24,
      padding: const EdgeInsets.all(Tk.s16),
      child: Row(
        children: [
          IconOrb(icon: icon, size: 44),
          const SizedBox(width: 12),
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

/// Large, bold feature card that sells the app's smartest feature.
class _ChefHero extends StatelessWidget {
  const _ChefHero({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.cta,
    required this.chips,
    required this.onTap,
  });
  final String eyebrow, title, subtitle, cta;
  final List<String> chips;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(32);
    return Container(
      decoration: BoxDecoration(
        borderRadius: br,
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF1B6B58), Color(0xFF0E3F33), Color(0xFF08241D)],
        ),
        border: Border.all(color: Tk.mint.withValues(alpha: 0.6), width: 1.4),
        boxShadow: [
          BoxShadow(color: Tk.mint.withValues(alpha: 0.28), blurRadius: 36, spreadRadius: -6),
          BoxShadow(color: Colors.black.withValues(alpha: 0.4), blurRadius: 20, offset: const Offset(0, 10)),
        ],
      ),
      child: ClipRRect(
        borderRadius: br,
        child: Stack(
          children: [
            PositionedDirectional(
              end: -34,
              top: -26,
              child: Icon(LucideIcons.chefHat, size: 190, color: Tk.mint.withValues(alpha: 0.10)),
            ),
            PositionedDirectional(
              start: -60,
              bottom: -70,
              child: Container(
                width: 190,
                height: 190,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [Tk.teal.withValues(alpha: 0.30), Tk.teal.withValues(alpha: 0)]),
                ),
              ),
            ),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.all(Tk.s24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const IconOrb(icon: LucideIcons.sparkles, size: 46),
                          const SizedBox(width: 12),
                          Text(eyebrow, style: context.tt.labelLarge?.copyWith(color: Tk.mint, fontWeight: FontWeight.w700)),
                        ],
                      ),
                      const SizedBox(height: Tk.s20),
                      Text(title, style: context.tt.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w800, height: 1.25)),
                      const SizedBox(height: Tk.s8),
                      Text(subtitle, style: context.tt.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.72), height: 1.55)),
                      const SizedBox(height: Tk.s16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: chips
                            .map((c) => Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.07),
                                    borderRadius: BorderRadius.circular(30),
                                    border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                                  ),
                                  child: Text(c, style: context.tt.labelMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
                                ))
                            .toList(),
                      ),
                      const SizedBox(height: Tk.s20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: onTap,
                          style: FilledButton.styleFrom(
                            backgroundColor: Tk.mint,
                            foregroundColor: const Color(0xFF03211A),
                            minimumSize: const Size(64, 56),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          ),
                          icon: const Icon(LucideIcons.chefHat, size: 20),
                          label: Text(cta),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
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
