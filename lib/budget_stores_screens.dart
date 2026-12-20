import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tawfeeri/undo.dart';
import 'package:tawfeeri/store_prices_sheet.dart';
import 'package:tawfeeri/add_forms.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:tawfeeri/common_widgets.dart';
import 'package:tawfeeri/design_kit.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:tawfeeri/manage_widgets.dart';
import 'package:tawfeeri/models.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/text_utils.dart';
import 'package:tawfeeri/tr.dart';
import 'package:tawfeeri/tokens.dart';

/// Digits in the app language (Arabic-Indic in Arabic).
String nd(BuildContext context, int n) => localizeDigits('$n', Localizations.localeOf(context).languageCode);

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

    return AppPage(
      title: l10n.budgetTitle,
      fab: AppFab(label: ds.newExpense, onPressed: () => _expense(context, ref)),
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
          // 1. The budget
          sumAsync.when(
            loading: () => const SkeletonBlock(height: 330, glow: true),
            error: (_, __) => AppEmpty(icon: LucideIcons.alertCircle, message: l10n.errorGeneric),
            data: (sum) {
              final active = sum.activeBudget;
              final ratio = (active != null && active.amount.minor > 0) ? (sum.spentInPeriod.minor / active.amount.minor).clamp(0.0, 1.0) : 0.0;
              final usedPct = (ratio * 100).round();
              final statusColor = sum.isExceeded ? context.sem.danger : (sum.isNearLimit ? context.sem.warning : context.sem.success);
              final statusText = sum.isExceeded ? l10n.budgetExceededAlert : (sum.isNearLimit ? l10n.budgetNearAlert : ds.statusGood);
              final barColor = sum.isExceeded ? context.sem.danger : (sum.isNearLimit ? context.sem.warning : Tk.accent);
              return Reveal(
                child: HeroCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(l10n.currentBudget, style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w900))),
                          if (active != null)
                            AppChip(
                              icon: sum.isExceeded || sum.isNearLimit ? LucideIcons.alertTriangle : Icons.check_rounded,
                              color: statusColor,
                              label: statusText,
                            ),
                        ],
                      ),
                      const SizedBox(height: Tk.s16),
                      Text(l10n.remainingBudget, style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText)),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          formatMoney(sum.remaining, context),
                          style: context.tt.displaySmall?.copyWith(fontSize: 52, fontWeight: FontWeight.w900, color: sum.isExceeded ? context.sem.danger : context.cs.onSurface, height: 1.1),
                        ),
                      ),
                      if (active != null) ...[
                        const SizedBox(height: Tk.s16),
                        AppProgress(value: ratio, height: 14, color: barColor),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Text('${nd(context, usedPct)}% ${ds.consumed}', style: context.tt.labelLarge?.copyWith(fontWeight: FontWeight.w800)),
                            const Spacer(),
                            Text('${nd(context, 100 - usedPct)}% ${ds.leftPct}', style: context.tt.labelLarge?.copyWith(color: context.sem.mutedText, fontWeight: FontWeight.w700)),
                          ],
                        ),
                        const SizedBox(height: Tk.s16),
                        Row(
                          children: [
                            Expanded(child: _StatCell(icon: LucideIcons.wallet, label: l10n.budgetAmount, value: formatMoney(active.amount, context))),
                            const SizedBox(width: 10),
                            Expanded(child: _StatCell(icon: LucideIcons.receipt, label: l10n.spentSoFar, value: formatMoney(sum.spentInPeriod, context))),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(child: _StatCell(icon: LucideIcons.calendar, label: l10n.avgDailySpend, value: formatMoney(sum.avgDailySpend, context))),
                            const SizedBox(width: 10),
                            Expanded(child: _StatCell(icon: Icons.trending_up_rounded, label: l10n.weeklySpend, value: formatMoney(sum.weeklySpend, context))),
                          ],
                        ),
                      ] else ...[
                        const SizedBox(height: Tk.s12),
                        Text(l10n.noBudgetSet, style: context.tt.bodyMedium?.copyWith(color: context.sem.mutedText, height: 1.5)),
                      ],
                      const SizedBox(height: Tk.s16),
                      SizedBox(
                        width: double.infinity,
                        child: AppPill(
                          label: active != null ? l10n.edit : l10n.setBudgetNow,
                          icon: LucideIcons.slidersHorizontal,
                          filled: true,
                          onTap: () => _setBudget(context, ref, active),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: Tk.s20),

          // 2. Last 7 days
          AppSection(ds.weekTitle),
          chartAsync.when(
            loading: () => const SkeletonBlock(height: 200),
            error: (_, __) => const SizedBox.shrink(),
            data: (points) {
              final maxY = points.fold<double>(10, (m, p) => p.total.major > m ? p.total.major.toDouble() : m) * 1.2;
              final total = points.fold<int>(0, (a, p) => a + p.total.minor);
              return AppCard(
                radius: 24,
                padding: const EdgeInsets.fromLTRB(Tk.s16, Tk.s16, Tk.s16, Tk.s12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.weeklySpend, style: context.tt.labelMedium?.copyWith(color: context.sem.mutedText)),
                    const SizedBox(height: 2),
                    Text(formatMoney(Money(total), context), style: context.tt.headlineSmall?.copyWith(fontWeight: FontWeight.w900)),
                    const SizedBox(height: Tk.s12),
                    SizedBox(
                      height: 150,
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
                                  final today = i == points.length - 1;
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      nd(context, int.tryParse(points[i].day.substring(8, 10)) ?? 0),
                                      style: context.tt.labelSmall?.copyWith(
                                        color: today ? context.cs.onSurface : context.sem.mutedText,
                                        fontWeight: today ? FontWeight.w900 : FontWeight.w500,
                                      ),
                                    ),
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
                                  color: i == points.length - 1 ? Tk.accent : Tk.accent.withValues(alpha: 0.38),
                                  width: 18,
                                  borderRadius: BorderRadius.circular(8),
                                  backDrawRodData: BackgroundBarChartRodData(show: true, toY: maxY, color: context.sem.raised),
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
          const SizedBox(height: Tk.s20),

          // 3. Where the money goes, then the expense list
          expAsync.when(
            loading: () => const SkeletonList(count: 4, padding: EdgeInsets.zero),
            error: (_, __) => AppEmpty(icon: LucideIcons.alertCircle, message: l10n.errorGeneric),
            data: (expenses) {
              if (expenses.isEmpty) {
                return SizedBox(
                  height: 300,
                  child: AppEmpty(
                    icon: LucideIcons.receipt,
                    message: l10n.noDataYet,
                    actionLabel: l10n.addExpense,
                    onAction: () => _expense(context, ref),
                  ),
                );
              }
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
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppSection(l10n.analyticsTitle),
                  AppCard(
                    radius: 24,
                    padding: const EdgeInsets.all(Tk.s16),
                    child: Column(
                      children: [
                        for (var i = 0; i < entries.take(5).length; i++) ...[
                          if (i > 0) const SizedBox(height: 14),
                          _CategoryRow(
                            rank: i + 1,
                            name: catName(entries[i].key),
                            amount: formatMoney(Money(entries[i].value), context),
                            share: total == 0 ? 0.0 : entries[i].value / total,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: Tk.s20),
                  Row(
                    children: [
                      Expanded(child: AppSection(tr(context, 'المصروفات', 'Expenses'))),
                      AppChip(label: nd(context, expenses.length)),
                    ],
                  ),
                  for (final e in expenses) ...[
                    AppTile(
                      onTap: () => _expense(context, ref, existing: e),
                      leading: const IconBadge(icon: LucideIcons.receipt, size: 46),
                      title: formatMoney(e.amount, context),
                      subtitle: '${e.spentAt.substring(0, 10)}'
                          '${e.categoryCode != null ? ' • ${catName(e.categoryCode!)}' : ''}'
                          '${e.note != null ? ' • ${e.note}' : ''}',
                      trailing: MiniAction(
                        icon: LucideIcons.trash2,
                        color: context.sem.danger,
                        onTap: () async {
                          if (e.id == null) return;
                          await deleteWithUndo(context, ref, 'expenses', e.id!);
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// A figure with an icon and caption, shown in a solid box.
class _StatCell extends StatelessWidget {
  const _StatCell({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: context.sem.raised, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Icon(icon, size: 20, color: context.sem.accentText),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tt.labelSmall?.copyWith(color: context.sem.mutedText)),
                const SizedBox(height: 2),
                Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One spending category: rank, name, amount, share bar.
class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.rank, required this.name, required this.amount, required this.share});
  final int rank;
  final String name, amount;
  final double share;
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: rank == 1 ? Tk.accent : context.sem.raised, borderRadius: BorderRadius.circular(9)),
              child: Text(nd(context, rank), style: context.tt.labelMedium?.copyWith(fontWeight: FontWeight.w900, color: rank == 1 ? Colors.white : context.sem.mutedText)),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tt.bodyMedium?.copyWith(fontWeight: FontWeight.w800))),
            Text(amount, style: context.tt.labelLarge?.copyWith(fontWeight: FontWeight.w900)),
            const SizedBox(width: 8),
            SizedBox(
              width: 44,
              child: Text('${nd(context, (share * 100).round())}%', textAlign: TextAlign.end, style: context.tt.labelMedium?.copyWith(color: context.sem.mutedText, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        AppProgress(value: share, height: 8),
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

    return AppPage(
      title: l10n.storesTitle,
      fab: AppFab(label: l10n.addStore, onPressed: () => _open(context, ref)),
      body: storesAsync.when(
        loading: () => const SkeletonList(count: 5),
        error: (_, __) => AppEmpty(icon: LucideIcons.alertCircle, message: l10n.errorGeneric),
        data: (stores) {
          if (stores.isEmpty) {
            return AppEmpty(
              icon: LucideIcons.store,
              message: l10n.noDataYet,
              actionLabel: l10n.addStore,
              onAction: () => _open(context, ref),
            );
          }
          return bentoList(
            padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, 110),
            children: [
              ManageHero(
                icon: LucideIcons.store,
                label: l10n.storesTitle,
                value: '${stores.length}',
                stats: [
                  (label: tr(context, 'المفضلة', 'Favorites'), value: '${stores.where((x) => x.isFavorite).length}'),
                  (label: l10n.delivers, value: '${stores.where((x) => x.delivers).length}'),
                ],
              ),
              for (final s in stores)
                BentoTile(
                  onTap: () => _open(context, ref, existing: s),
                  leading: const IconBadge(icon: LucideIcons.store, size: 44),
                  title: s.name,
                  subtitle: '${_typeLabel(s.type, l10n)}${s.area != null ? ' • ${s.area}' : ''}',
                  extra: s.delivers ? StatusTag(label: l10n.delivers, color: Tk.accent) : null,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      MiniAction(
                        icon: s.isFavorite ? Icons.star_rounded : Icons.star_border_rounded,
                        color: s.isFavorite ? Tk.accent : null,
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
                          await deleteWithUndo(context, ref, 'stores', s.id!);
                        },
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

// ═════════════════════════════ Products ══════════════════════════════════

/// Display order of the built-in product categories. Unknown (future or
/// user-added) categories follow in database order.
const List<String> _kCategoryOrder = [
  'grains', 'flour_baking', 'bakery', 'legumes', 'vegetables', 'herbs', 'fruits',
  'meat', 'poultry', 'fish', 'deli', 'dairy', 'oils', 'spices', 'nuts', 'sweets',
  'canned', 'pantry', 'beverages', 'snacks', 'frozen', 'household',
];

IconData _categoryIcon(String? code) {
  switch (code) {
    case 'grains':
      return Icons.grain;
    case 'flour_baking':
      return Icons.cake;
    case 'bakery':
      return Icons.bakery_dining;
    case 'legumes':
      return Icons.grass;
    case 'vegetables':
      return Icons.eco;
    case 'herbs':
      return Icons.spa;
    case 'fruits':
      return Icons.local_florist;
    case 'meat':
      return Icons.restaurant;
    case 'poultry':
      return Icons.lunch_dining;
    case 'fish':
      return Icons.set_meal;
    case 'deli':
      return Icons.fastfood;
    case 'dairy':
      return Icons.egg;
    case 'oils':
      return Icons.water_drop;
    case 'spices':
      return Icons.whatshot;
    case 'nuts':
      return Icons.cookie;
    case 'sweets':
      return Icons.icecream;
    case 'canned':
      return Icons.inventory_2;
    case 'pantry':
      return Icons.kitchen;
    case 'beverages':
      return Icons.local_cafe;
    case 'snacks':
      return Icons.cookie_outlined;
    case 'frozen':
      return Icons.ac_unit;
    case 'household':
      return Icons.cleaning_services;
    default:
      return LucideIcons.tag;
  }
}

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  String _query = '';
  int? _categoryId; // null = all categories

  Future<void> _add() async {
    final r = await ProductForm.show(context, initialCategoryId: _categoryId);
    final p = r?.product;
    if (p == null) return;
    await ref.read(storeProductRepoProvider).saveProduct(p);
    refreshAllData(ref);
  }

  Future<void> _edit(Product p) async {
    final r = await ProductForm.show(context, existing: p);
    if (r == null) return;
    final repo = ref.read(storeProductRepoProvider);
    if (r.deleted) {
      // Built-in products cannot be deleted (the catalogue would restore them).
      if (p.id != null && mounted) await deleteWithUndo(context, ref, 'products', p.id!, onlyIf: 'is_seed = 0');
      return;
    } else if (r.product != null) {
      await repo.saveProduct(r.product!);
    }
    refreshAllData(ref);
  }

  Future<void> _editPrice(Product p, String lang) async {
    final m = await PriceForm.show(context, name: p.localizedName(lang), current: p.defaultPrice);
    if (m == null || p.id == null) return;
    await ref.read(storeProductRepoProvider).updateProductDefaultPrice(p.id!, m);
    await ref.read(shoppingRepoProvider).repriceActiveList();
    refreshAllData(ref);
  }

  List<CategoryItem> _sortedCategories(List<CategoryItem> cats) {
    final list = cats.where((c) => c.kind == 'product').toList();
    int rank(CategoryItem c) {
      final i = _kCategoryOrder.indexOf(c.code);
      return i < 0 ? _kCategoryOrder.length + c.id : i;
    }

    list.sort((a, b) => rank(a).compareTo(rank(b)));
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final ds = DS.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final prodsAsync = ref.watch(productsProvider);
    final cats = _sortedCategories(ref.watch(categoriesProvider).valueOrNull ?? const <CategoryItem>[]);
    final catById = {for (final c in cats) c.id: c};
    final all = prodsAsync.valueOrNull ?? const <Product>[];
    final counts = <int?, int>{};
    for (final p in all) {
      counts[p.categoryId] = (counts[p.categoryId] ?? 0) + 1;
    }
    // A category that disappeared (should not happen) must not hide everything.
    final activeCat = (_categoryId != null && catById.containsKey(_categoryId)) ? _categoryId : null;

    return AppPage(
      title: l10n.productsTitle,
      subtitle: all.isEmpty ? null : tr(context, '${all.length} منتج', '${all.length} products'),
      fab: AppFab(label: l10n.add, onPressed: _add),
      header: Padding(
        padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppSearch(hint: l10n.search, onChanged: (v) => setState(() => _query = v)),
            const SizedBox(height: 8),
            const EstimatedPriceBadge(),
            const SizedBox(height: 8),
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: AppPill(
                      label: '${tr(context, 'الكل', 'All')} (${all.length})',
                      filled: activeCat == null,
                      onTap: () => setState(() => _categoryId = null),
                    ),
                  ),
                  for (final c in cats)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: AppPill(
                        label: '${c.localizedName(lang)} (${counts[c.id] ?? 0})',
                        icon: _categoryIcon(c.code),
                        filled: activeCat == c.id,
                        onTap: () => setState(() => _categoryId = c.id),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: prodsAsync.when(
        loading: () => const SkeletonList(count: 7, itemHeight: 70),
        error: (_, __) => AppEmpty(icon: LucideIcons.alertCircle, message: l10n.errorGeneric),
        data: (items) {
          final filtered = items.where((p) {
            if (activeCat != null && p.categoryId != activeCat) return false;
            if (_query.trim().isEmpty) return true;
            final cat = catById[p.categoryId];
            return matchesQuery(_query, [p.nameAr, p.nameEn, cat?.nameAr, cat?.nameEn]);
          }).toList();
          if (filtered.isEmpty) {
            return AppEmpty(icon: LucideIcons.tag, message: ds.nothingFound);
          }

          // Group by category in display order; uncategorised go last.
          final groups = <int?, List<Product>>{};
          for (final p in filtered) {
            final key = catById.containsKey(p.categoryId) ? p.categoryId : null;
            groups.putIfAbsent(key, () => []).add(p);
          }
          final rows = <Object>[]; // CategoryItem? header marker or Product
          for (final c in cats) {
            final list = groups[c.id];
            if (list == null) continue;
            list.sort((a, b) => normalizeText(a.localizedName(lang)).compareTo(normalizeText(b.localizedName(lang))));
            rows.add(c);
            rows.addAll(list);
          }
          final loose = groups[null];
          if (loose != null) {
            loose.sort((a, b) => normalizeText(a.localizedName(lang)).compareTo(normalizeText(b.localizedName(lang))));
            rows.add(_Uncategorised(loose.length));
            rows.addAll(loose);
          }
          rows.insert(
            0,
            ManageHero(
              icon: LucideIcons.tag,
              label: l10n.productsTitle,
              value: '${all.length}',
              stats: [
                (label: tr(context, 'التصنيفات', 'Categories'), value: '${cats.length}'),
                (label: tr(context, 'بسعر محدد', 'Priced'), value: '${all.where((x) => x.defaultPrice != null).length}'),
              ],
            ),
          );

          return bentoList(
            padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, 110),
            children: [
              for (final row in rows)
                if (row is Widget)
                  row
                else if (row is CategoryItem)
                  _ProductGroupHeader(icon: _categoryIcon(row.code), title: row.localizedName(lang), count: groups[row.id]?.length ?? 0)
                else if (row is _Uncategorised)
                  _ProductGroupHeader(icon: LucideIcons.tag, title: tr(context, 'بدون تصنيف', 'Uncategorised'), count: row.count)
                else if (row is Product)
                  BentoTile(
                    onTap: () => _edit(row),
                    leading: IconBadge(icon: _categoryIcon(catById[row.categoryId]?.code), size: 40),
                    title: row.localizedName(lang),
                    subtitle: localizedUnit(row.unit, l10n),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _editPrice(row, lang),
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                            decoration: BoxDecoration(color: context.sem.raised, borderRadius: BorderRadius.circular(12)),
                            child: Text(
                              row.defaultPrice != null ? formatMoney(row.defaultPrice!, context) : '-',
                              style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800, color: context.sem.accentText),
                            ),
                          ),
                        ),
                        MiniAction(
                          icon: LucideIcons.store,
                          tooltip: l10n.recordStorePrice,
                          onTap: () => showStorePrices(context, row),
                        ),
                      ],
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

class _Uncategorised {
  const _Uncategorised(this.count);
  final int count;
}

class _ProductGroupHeader extends StatelessWidget {
  const _ProductGroupHeader({required this.icon, required this.title, required this.count});
  final IconData icon;
  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
      child: Row(
        children: [
          IconBadge(icon: icon, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Text(title, style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: context.sem.raised, borderRadius: BorderRadius.circular(12)),
            child: Text('$count', style: context.tt.labelLarge?.copyWith(color: context.sem.accentText, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}
