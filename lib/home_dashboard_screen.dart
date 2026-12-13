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

class HomeDashboardScreen extends ConsumerWidget {
  const HomeDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final budgetAsync = ref.watch(budgetSummaryProvider);
    final membersAsync = ref.watch(householdMembersProvider);
    final planAsync = ref.watch(activeMealPlanProvider);
    final invAsync = ref.watch(inventoryListProvider);
    final shopAsync = ref.watch(activeShoppingListProvider);
    final chartAsync = ref.watch(dailySpendProvider);

    final todayStr = DateTime.now().toIso8601String().substring(0, 10);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset('assets/logo_mark_gold.png', width: 28, height: 28),
            const SizedBox(width: 10),
            Text(l10n.appShortName),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.bell),
            onPressed: () => context.push('/notifications'),
            tooltip: l10n.notificationsTitle,
          ),
          IconButton(
            icon: const Icon(LucideIcons.scanLine),
            onPressed: () => context.push('/invoice-scanner'),
            tooltip: l10n.invoiceScannerTitle,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => refreshAllData(ref),
        child: ListView(
          padding: const EdgeInsets.all(Tk.s16),
          children: [
            Text(l10n.homeGreeting, style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(l10n.homeSubtitle, style: context.tt.bodyMedium?.copyWith(color: context.sem.mutedText)),
            const SizedBox(height: Tk.s16),

            // Budget Summary Card
            budgetAsync.when(
              loading: () => const Card(child: Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))),
              error: (_, __) => EmptyStateCard(icon: LucideIcons.alertCircle, message: l10n.errorGeneric),
              data: (sum) {
                final active = sum.activeBudget;
                final ratio = (active != null && active.amount.minor > 0)
                    ? (sum.spentInPeriod.minor / active.amount.minor).clamp(0.0, 1.0)
                    : 0.0;
                return Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(Tk.r20),
                    onTap: () => context.push('/budget'),
                    child: Padding(
                      padding: const EdgeInsets.all(Tk.s16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(LucideIcons.wallet, color: context.cs.primary),
                              const SizedBox(width: 8),
                              Text(l10n.currentBudget, style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                              const Spacer(),
                              if (active == null)
                                TextButton(onPressed: () => context.push('/budget'), child: Text(l10n.setBudgetNow)),
                            ],
                          ),
                          if (active != null) ...[
                            const SizedBox(height: Tk.s12),
                            Row(
                              children: [
                                Expanded(child: _MetricCol(label: l10n.currentBudget, value: formatMoney(active.amount, context))),
                                Expanded(child: _MetricCol(label: l10n.spentSoFar, value: formatMoney(sum.spentInPeriod, context))),
                                Expanded(
                                  child: _MetricCol(
                                    label: l10n.remainingBudget,
                                    value: formatMoney(sum.remaining, context),
                                    color: sum.isExceeded ? context.sem.danger : context.sem.success,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: Tk.s12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: ratio,
                                minHeight: 8,
                                color: sum.isExceeded
                                    ? context.sem.danger
                                    : (sum.isNearLimit ? context.sem.warning : context.cs.primary),
                              ),
                            ),
                            if (sum.isExceeded || sum.isNearLimit) ...[
                              const SizedBox(height: 8),
                              Text(
                                sum.isExceeded ? l10n.budgetExceededAlert : l10n.budgetNearAlert,
                                style: context.tt.labelMedium?.copyWith(
                                  color: sum.isExceeded ? context.sem.danger : context.sem.warning,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ] else
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(l10n.noBudgetSet, style: context.tt.bodyMedium?.copyWith(color: context.sem.mutedText)),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: Tk.s16),

            // Quick Actions
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _showQuickExpenseDialog(context, ref),
                    icon: const Icon(LucideIcons.plusCircle, size: 18),
                    label: Text(l10n.quickAddExpense, overflow: TextOverflow.ellipsis),
                  ),
                ),
                const SizedBox(width: Tk.s12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => context.go('/meals'),
                    icon: const Icon(LucideIcons.sparkles, size: 18),
                    label: Text(l10n.quickGeneratePlan, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Tk.s12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => context.push('/smart-cook'),
                icon: const Icon(LucideIcons.chefHat, size: 18),
                label: Text(l10n.whatCanICook),
              ),
            ),
            const SizedBox(height: Tk.s20),

            // Household, Inventory & Shopping quick status row
            Row(
              children: [
                Expanded(
                  child: _SummaryMiniCard(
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
                  child: _SummaryMiniCard(
                    icon: LucideIcons.package,
                    title: l10n.inventoryStatus,
                    value: invAsync.maybeWhen(
                      data: (list) => l10n.itemsCount(list.length),
                      orElse: () => '...',
                    ),
                    onTap: () => context.go('/inventory'),
                  ),
                ),
                const SizedBox(width: Tk.s12),
                Expanded(
                  child: _SummaryMiniCard(
                    icon: LucideIcons.shoppingCart,
                    title: l10n.shoppingListSummary,
                    value: shopAsync.maybeWhen(
                      data: (s) => l10n.itemsCount(s.items.where((i) => !i.isBought).length),
                      orElse: () => '...',
                    ),
                    onTap: () => context.go('/shopping'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Tk.s20),

            // Product Alerts (Expiring / Low Stock)
            invAsync.maybeWhen(
              data: (items) {
                final alerts = items.where((i) => i.isExpiringSoon() || i.isExpired() || i.isLowStock).toList();
                if (alerts.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionHeader(title: l10n.productAlerts, actionLabel: l10n.all, onAction: () => context.go('/inventory')),
                    const SizedBox(height: 8),
                    Card(
                      child: Column(
                        children: alerts.take(3).map((item) {
                          final label = item.isExpired()
                              ? l10n.expired
                              : (item.isExpiringSoon() ? l10n.expiringSoon : l10n.lowStock);
                          return ListTile(
                            leading: Icon(LucideIcons.alertTriangle, color: item.isExpired() ? context.sem.danger : context.sem.warning),
                            title: Text(item.name),
                            subtitle: Text('$label • ${item.quantity} ${localizedUnit(item.unit, l10n)}'),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: Tk.s20),
                  ],
                );
              },
              orElse: () => const SizedBox.shrink(),
            ),

            // Today's Meals / Next Meal
            SectionHeader(title: l10n.todayMeals, actionLabel: l10n.all, onAction: () => context.go('/meals')),
            const SizedBox(height: 8),
            planAsync.when(
              loading: () => const SizedBox(height: 60, child: Center(child: CircularProgressIndicator())),
              error: (_, __) => const SizedBox.shrink(),
              data: (data) {
                final todayMeals = data.items.where((m) => m.day == todayStr).toList();
                if (todayMeals.isEmpty) {
                  return EmptyStateCard(
                    icon: LucideIcons.calendar,
                    message: l10n.noMealPlanYet,
                    actionLabel: l10n.quickGeneratePlan,
                    onAction: () => context.go('/meals'),
                  );
                }
                return Card(
                  child: Column(
                    children: todayMeals.map((m) {
                      return ListTile(
                        leading: Icon(LucideIcons.utensils, color: context.cs.primary),
                        title: Text(m.displayTitle(lang)),
                        subtitle: Text('${_mealTypeLabel(m.mealType, l10n)} • ${formatMoney(m.estCost, context)}'),
                        trailing: m.cooked ? Icon(LucideIcons.checkCircle2, color: context.sem.success) : null,
                        onTap: m.recipeId != null ? () => context.push('/recipes/${m.recipeId}') : null,
                      );
                    }).toList(),
                  ),
                );
              },
            ),
            const SizedBox(height: Tk.s20),

            // Expenses Chart
            SectionHeader(title: l10n.expensesChart, actionLabel: l10n.analyticsTitle, onAction: () => context.push('/budget')),
            const SizedBox(height: 8),
            chartAsync.when(
              loading: () => const SizedBox(height: 160, child: Center(child: CircularProgressIndicator())),
              error: (_, __) => const SizedBox.shrink(),
              data: (points) {
                final maxY = points.fold<double>(10, (m, p) => p.total.major > m ? p.total.major : m) * 1.2;
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(Tk.s16),
                    child: SizedBox(
                      height: 170,
                      child: BarChart(
                        BarChartData(
                          maxY: maxY,
                          borderData: FlBorderData(show: false),
                          gridData: const FlGridData(show: false),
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
                                  return Text(points[idx].day.substring(8, 10), style: context.tt.labelSmall);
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
                                  color: context.cs.primary,
                                  width: 16,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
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

class _MetricCol extends StatelessWidget {
  const _MetricCol({required this.label, required this.value, this.color});
  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.tt.labelSmall?.copyWith(color: context.sem.mutedText)),
        const SizedBox(height: 2),
        Text(value, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: color)),
      ],
    );
  }
}

class _SummaryMiniCard extends StatelessWidget {
  const _SummaryMiniCard({required this.icon, required this.title, required this.value, required this.onTap});
  final IconData icon;
  final String title;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(Tk.r20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Tk.s12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20, color: context.cs.primary),
              const SizedBox(height: 8),
              Text(title, style: context.tt.labelSmall?.copyWith(color: context.sem.mutedText), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 2),
              Text(value, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}
