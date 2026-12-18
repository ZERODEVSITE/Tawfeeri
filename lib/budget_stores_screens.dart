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
              final barColor = sum.isExceeded ? context.sem.danger : (sum.isNearLimit ? context.sem.warning : Tk.accent);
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
                              color: Tk.accent,
                              width: 16,
                              borderRadius: BorderRadius.circular(8),
                              backDrawRodData: BackgroundBarChartRodData(show: true, toY: maxY, color: context.sem.softBorder),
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
                            await deleteWithUndo(context, ref, 'expenses', e.id!);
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
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.tt.labelSmall?.copyWith(color: context.sem.mutedText)),
        const SizedBox(height: 2),
        Text(value, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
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
            itemCount: stores.length + 1,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, idx) {
              if (idx == 0) {
                return ManageHero(
                  icon: LucideIcons.store,
                  label: l10n.storesTitle,
                  value: '${stores.length}',
                  stats: [
                    (label: tr(context, 'المفضلة', 'Favorites'), value: '${stores.where((x) => x.isFavorite).length}'),
                    (label: l10n.delivers, value: '${stores.where((x) => x.delivers).length}'),
                  ],
                );
              }
              final s = stores[idx - 1];
              return Reveal(
                delayMs: (idx.clamp(0, 8)) * 40,
                child: GlassTile(
                  onTap: () => _open(context, ref, existing: s),
                  leading: IconOrb(icon: LucideIcons.store, size: 48, color: s.isFavorite ? context.sem.gold : Tk.accent),
                  title: s.name,
                  subtitle: '${_typeLabel(s.type, l10n)}${s.area != null ? ' • ${s.area}' : ''}',
                  extra: s.delivers ? StatusTag(label: l10n.delivers, color: Tk.accent) : null,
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
                          await deleteWithUndo(context, ref, 'stores', s.id!);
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

    return GlassPage(
      title: l10n.productsTitle,
      subtitle: all.isEmpty ? null : tr(context, '${all.length} منتج', '${all.length} products'),
      fab: GlowFab(label: l10n.add, onPressed: _add),
      header: Padding(
        padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GlassSearch(hint: l10n.search, onChanged: (v) => setState(() => _query = v)),
            const SizedBox(height: 8),
            const EstimatedPriceBadge(),
            const SizedBox(height: 8),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: GlassPill(
                      label: '${tr(context, 'الكل', 'All')} (${all.length})',
                      filled: activeCat == null,
                      onTap: () => setState(() => _categoryId = null),
                    ),
                  ),
                  for (final c in cats)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: GlassPill(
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
        error: (_, __) => GlassEmpty(icon: LucideIcons.alertCircle, message: l10n.errorGeneric),
        data: (items) {
          final filtered = items.where((p) {
            if (activeCat != null && p.categoryId != activeCat) return false;
            if (_query.trim().isEmpty) return true;
            final cat = catById[p.categoryId];
            return matchesQuery(_query, [p.nameAr, p.nameEn, cat?.nameAr, cat?.nameEn]);
          }).toList();
          if (filtered.isEmpty) {
            return GlassEmpty(icon: LucideIcons.tag, message: ds.nothingFound);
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

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, 110),
            itemCount: rows.length,
            itemBuilder: (context, idx) {
              final row = rows[idx];
              if (row is Widget) return row;
              if (row is CategoryItem) {
                return _ProductGroupHeader(
                  icon: _categoryIcon(row.code),
                  title: row.localizedName(lang),
                  count: groups[row.id]?.length ?? 0,
                );
              }
              if (row is _Uncategorised) {
                return _ProductGroupHeader(
                  icon: LucideIcons.tag,
                  title: tr(context, 'بدون تصنيف', 'Uncategorised'),
                  count: row.count,
                );
              }
              final p = row as Product;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GlassTile(
                  onTap: () => _edit(p),
                  leading: IconOrb(icon: _categoryIcon(catById[p.categoryId]?.code), size: 44),
                  title: p.localizedName(lang),
                  subtitle: localizedUnit(p.unit, l10n),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _editPrice(p, lang),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(color: Tk.accent.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
                          child: Text(
                            p.defaultPrice != null ? formatMoney(p.defaultPrice!, context) : '-',
                            style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800, color: Tk.accent),
                          ),
                        ),
                      ),
                      MiniAction(
                        icon: LucideIcons.store,
                        tooltip: l10n.recordStorePrice,
                        onTap: () => showStorePrices(context, p),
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
          IconOrb(icon: icon, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Text(title, style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: Tk.accent.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
            child: Text('$count', style: context.tt.labelLarge?.copyWith(color: Tk.accent, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}
