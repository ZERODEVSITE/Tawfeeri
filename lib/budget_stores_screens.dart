import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tawfeeri/add_forms.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:tawfeeri/common_widgets.dart';
import 'package:tawfeeri/design_kit.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:tawfeeri/models.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/tokens.dart';

class BudgetScreen extends ConsumerWidget {
  const BudgetScreen({super.key});

  Future<void> _setBudget(BuildContext context, WidgetRef ref, Budget? current) async {
    final b = await BudgetForm.show(context, current: current);
    if (b == null) return;
    await ref.read(budgetRepoProvider).setBudget(b);
    refreshAllData(ref);
  }

  Future<void> _expense(BuildContext context, WidgetRef ref, {Expense? existing}) async {
    final e = await ExpenseForm.show(context, existing: existing);
    if (e == null) return;
    await ref.read(budgetRepoProvider).saveExpense(e);
    refreshAllData(ref);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final ds = DS.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final sumAsync = ref.watch(budgetSummaryProvider);
    final expAsync = ref.watch(expensesProvider);
    final chartAsync = ref.watch(dailySpendProvider);
    final cats = ref.watch(categoriesProvider).valueOrNull ?? [];

    return GlassPage(
      title: l10n.budgetTitle,
      fab: GlowFab(label: ds.newExpense, onPressed: () => _expense(context, ref)),
      actions: [
        BarAction(
          icon: LucideIcons.slidersHorizontal,
          tooltip: l10n.setBudgetNow,
          onTap: () => _setBudget(context, ref, sumAsync.valueOrNull?.activeBudget),
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, 110),
        children: [
          sumAsync.when(
            loading: () => const SkeletonBlock(height: 230, glow: true),
            error: (_, __) => GlassEmpty(icon: LucideIcons.alertCircle, message: l10n.errorGeneric),
            data: (sum) {
              final active = sum.activeBudget;
              final ratio = (active != null && active.amount.minor > 0)
                  ? (sum.spentInPeriod.minor / active.amount.minor).clamp(0.0, 1.0)
                  : 0.0;
              final barColor = sum.isExceeded ? context.sem.danger : (sum.isNearLimit ? context.sem.warning : Tk.mint);
              return Reveal(
                child: GlassCard(
                  glow: true,
                  padding: const EdgeInsets.all(Tk.s20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: CardEyebrow(l10n.currentBudget)),
                          GlassPill(label: l10n.edit, icon: LucideIcons.slidersHorizontal, onTap: () => _setBudget(context, ref, active)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(l10n.remainingBudget, style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          formatMoney(sum.remaining, context),
                          style: context.tt.displaySmall?.copyWith(fontWeight: FontWeight.w800, color: barColor, height: 1.1),
                        ),
                      ),
                      if (active != null) ...[
                        const SizedBox(height: Tk.s16),
                        GlowBar(value: 1 - ratio, color: barColor),
                        const SizedBox(height: 8),
                        Text(
                          '${((1 - ratio) * 100).round()}% ${ds.leftPct}',
                          style: context.tt.labelMedium?.copyWith(color: barColor, fontWeight: FontWeight.w700),
                        ),
                      ] else ...[
                        const SizedBox(height: 8),
                        Text(l10n.noBudgetSet, style: context.tt.bodyMedium?.copyWith(color: context.sem.mutedText)),
                      ],
                      const SizedBox(height: Tk.s20),
                      Row(
                        children: [
                          Expanded(child: _Stat(label: l10n.budgetAmount, value: active != null ? formatMoney(active.amount, context) : '-')),
                          Expanded(child: _Stat(label: l10n.spentSoFar, value: formatMoney(sum.spentInPeriod, context))),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(child: _Stat(label: l10n.avgDailySpend, value: formatMoney(sum.avgDailySpend, context))),
                          Expanded(child: _Stat(label: l10n.weeklySpend, value: formatMoney(sum.weeklySpend, context))),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: Tk.s20),
          GlassSection(ds.weekTitle),
          chartAsync.when(
            loading: () => const SkeletonBlock(height: 150),
            error: (_, __) => const SizedBox.shrink(),
            data: (points) {
              final maxY = points.fold<double>(10, (m, p) => p.total.major > m ? p.total.major.toDouble() : m) * 1.2;
              return GlassCard(
                padding: const EdgeInsets.fromLTRB(Tk.s16, Tk.s20, Tk.s16, Tk.s12),
                child: SizedBox(
                  height: 160,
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
                              final i = val.toInt();
                              if (i < 0 || i >= points.length) return const SizedBox.shrink();
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(points[i].day.substring(8, 10), style: context.tt.labelSmall?.copyWith(color: context.sem.mutedText)),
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
                              toY: points[i].total.major.toDouble(),
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [Tk.teal.withValues(alpha: 0.75), Tk.mint],
                              ),
                              width: 16,
                              borderRadius: BorderRadius.circular(8),
                              backDrawRodData: BackgroundBarChartRodData(show: true, toY: maxY, color: Colors.white.withValues(alpha: 0.05)),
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
          const SizedBox(height: Tk.s20),
          GlassSection(l10n.analyticsTitle),
          expAsync.when(
            loading: () => const SkeletonList(count: 4, padding: EdgeInsets.zero),
            error: (_, __) => GlassEmpty(icon: LucideIcons.alertCircle, message: l10n.errorGeneric),
            data: (expenses) {
              if (expenses.isEmpty) {
                return SizedBox(
                  height: 300,
                  child: GlassEmpty(
                    icon: LucideIcons.receipt,
                    message: l10n.noDataYet,
                    actionLabel: l10n.addExpense,
                    onAction: () => _expense(context, ref),
                  ),
                );
              }
              // Category breakdown
              final byCat = <String, int>{};
              for (final e in expenses) {
                byCat[e.categoryCode ?? 'other'] = (byCat[e.categoryCode ?? 'other'] ?? 0) + e.amount.minor;
              }
              final total = byCat.values.fold<int>(0, (a, b) => a + b);
              final entries = byCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
              String catName(String code) {
                for (final c in cats) {
                  if (c.code == code) return c.localizedName(lang);
                }
                return code;
              }

              return Column(
                children: [
                  GlassCard(
                    child: Column(
                      children: entries.take(5).map((en) {
                        final share = total == 0 ? 0.0 : en.value / total;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(child: Text(catName(en.key), style: context.tt.bodyMedium?.copyWith(fontWeight: FontWeight.w700))),
                                  Text(formatMoney(Money(en.value), context), style: context.tt.labelLarge?.copyWith(fontWeight: FontWeight.w800)),
                                ],
                              ),
                              const SizedBox(height: 6),
                              GlowBar(value: share, height: 8),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: Tk.s16),
                  ...expenses.map((e) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GlassTile(
                        onTap: () => _expense(context, ref, existing: e),
                        leading: const IconOrb(icon: LucideIcons.receipt, size: 46),
                        title: formatMoney(e.amount, context),
                        subtitle: '${e.spentAt.substring(0, 10)}'
                            '${e.categoryCode != null ? ' • ${catName(e.categoryCode!)}' : ''}'
                            '${e.note != null ? ' • ${e.note}' : ''}',
                        trailing: MiniAction(
                          icon: LucideIcons.trash2,
                          color: context.sem.danger,
                          onTap: () async {
                            if (e.id == null) return;
                            await ref.read(budgetRepoProvider).deleteExpense(e.id!);
                            refreshAllData(ref);
                          },
                        ),
                      ),
                    );
                  }),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.color});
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
        Text(value, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800, color: color)),
      ],
    );
  }
}

// ═════════════════════════════ Stores ════════════════════════════════════

class StoresScreen extends ConsumerWidget {
  const StoresScreen({super.key});

  String _typeLabel(String t, AppL10n l10n) => switch (t) {
        'supermarket' => l10n.storeSupermarket,
        'grocery' => l10n.storeGrocery,
        'produce' => l10n.storeProduce,
        'butcher' => l10n.storeButcher,
        'poultry' => l10n.storePoultry,
        'fish' => l10n.storeFish,
        'bakery' => l10n.storeBakery,
        _ => t,
      };

  Future<void> _open(BuildContext context, WidgetRef ref, {Store? existing}) async {
    final s = await StoreForm.show(context, existing: existing);
    if (s == null) return;
    await ref.read(storeProductRepoProvider).saveStore(s);
    refreshAllData(ref);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final storesAsync = ref.watch(storesProvider);

    return GlassPage(
      title: l10n.storesTitle,
      fab: GlowFab(label: l10n.addStore, onPressed: () => _open(context, ref)),
      body: storesAsync.when(
        loading: () => const SkeletonList(count: 5),
        error: (_, __) => GlassEmpty(icon: LucideIcons.alertCircle, message: l10n.errorGeneric),
        data: (stores) {
          if (stores.isEmpty) {
            return GlassEmpty(
              icon: LucideIcons.store,
              message: l10n.noDataYet,
              actionLabel: l10n.addStore,
              onAction: () => _open(context, ref),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, 110),
            itemCount: stores.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, idx) {
              final s = stores[idx];
              return Reveal(
                delayMs: (idx.clamp(0, 8)) * 40,
                child: GlassTile(
                  onTap: () => _open(context, ref, existing: s),
                  leading: IconOrb(icon: LucideIcons.store, size: 48, color: s.isFavorite ? context.sem.gold : Tk.mint),
                  title: s.name,
                  subtitle: '${_typeLabel(s.type, l10n)}${s.area != null ? ' • ${s.area}' : ''}',
                  extra: s.delivers ? StatusTag(label: l10n.delivers, color: Tk.mint) : null,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      MiniAction(
                        icon: s.isFavorite ? Icons.star_rounded : Icons.star_border_rounded,
                        color: s.isFavorite ? context.sem.gold : null,
                        onTap: () async {
                          if (s.id == null) return;
                          await ref.read(storeProductRepoProvider).toggleFavoriteStore(s.id!, !s.isFavorite);
                          refreshAllData(ref);
                        },
                      ),
                      MiniAction(
                        icon: LucideIcons.trash2,
                        color: context.sem.danger,
                        onTap: () async {
                          if (s.id == null) return;
                          await ref.read(storeProductRepoProvider).deleteStore(s.id!);
                          refreshAllData(ref);
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// ═════════════════════════════ Products ══════════════════════════════════

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  String _query = '';

  Future<void> _add() async {
    final p = await ProductForm.show(context);
    if (p == null) return;
    await ref.read(storeProductRepoProvider).saveProduct(p);
    refreshAllData(ref);
  }

  Future<void> _editPrice(Product p, String lang) async {
    final m = await PriceForm.show(context, name: p.localizedName(lang), current: p.defaultPrice);
    if (m == null || p.id == null) return;
    await ref.read(storeProductRepoProvider).updateProductDefaultPrice(p.id!, m);
    refreshAllData(ref);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final ds = DS.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final prodsAsync = ref.watch(productsProvider);

    return GlassPage(
      title: l10n.productsTitle,
      fab: GlowFab(label: l10n.add, onPressed: _add),
      header: Padding(
        padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GlassSearch(hint: l10n.search, onChanged: (v) => setState(() => _query = v)),
            const SizedBox(height: 8),
            const EstimatedPriceBadge(),
          ],
        ),
      ),
      body: prodsAsync.when(
        loading: () => const SkeletonList(count: 7, itemHeight: 70),
        error: (_, __) => GlassEmpty(icon: LucideIcons.alertCircle, message: l10n.errorGeneric),
        data: (all) {
          final q = _query.trim().toLowerCase();
          final items = q.isEmpty
              ? all
              : all.where((p) => p.nameAr.toLowerCase().contains(q) || p.nameEn.toLowerCase().contains(q)).toList();
          if (items.isEmpty) {
            return GlassEmpty(icon: LucideIcons.tag, message: ds.nothingFound);
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, 110),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, idx) {
              final p = items[idx];
              return GlassTile(
                onTap: () => _editPrice(p, lang),
                leading: const IconOrb(icon: LucideIcons.tag, size: 44),
                title: p.localizedName(lang),
                subtitle: localizedUnit(p.unit, l10n),
                trailing: Text(
                  p.defaultPrice != null ? formatMoney(p.defaultPrice!, context) : '-',
                  style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800, color: Tk.mint),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
