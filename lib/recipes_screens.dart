import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tawfeeri/undo.dart';
import 'package:tawfeeri/allergy_widgets.dart';
import 'package:tawfeeri/add_forms.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:tawfeeri/common_widgets.dart';
import 'package:tawfeeri/design_kit.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:tawfeeri/manage_widgets.dart';
import 'package:tawfeeri/models.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/recipe_categories.dart';
import 'package:tawfeeri/text_utils.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/tr.dart';
import 'package:tawfeeri/units.dart';

class RecipesLibraryScreen extends ConsumerStatefulWidget {
  const RecipesLibraryScreen({super.key, this.initialCategory, this.initialTag});

  final String? initialCategory;
  final String? initialTag;

  @override
  ConsumerState<RecipesLibraryScreen> createState() => _RecipesLibraryScreenState();
}

class _RecipesLibraryScreenState extends ConsumerState<RecipesLibraryScreen> {
  String _query = '';
  String _cuisine = 'all';
  bool _favOnly = false;
  String? _category;
  String? _tag;

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory;
    _tag = widget.initialTag;
  }

  Future<void> _add() async {
    final d = await RecipeForm.show(context);
    if (d == null) return;
    await ref.read(recipeRepoProvider).saveRecipe(
          nameAr: d.nameAr,
          nameEn: d.nameEn,
          descriptionAr: d.description.isEmpty ? null : d.description,
          descriptionEn: d.description.isEmpty ? null : d.description,
          category: d.category,
          cuisine: d.cuisine,
          prepMinutes: d.prepMinutes,
          cookMinutes: d.cookMinutes,
          difficulty: d.difficulty,
          servings: d.servings,
          ingredients: d.ingredients
              .map((i) => (nameAr: i.name, nameEn: i.name, quantity: i.quantity, unit: i.unit, productId: null))
              .toList(),
          steps: d.steps.map((s) => (textAr: s, textEn: s)).toList(),
        );
    ref.invalidate(recipesProvider);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppL10n.of(context).savedSuccess)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final ds = DS.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final recipesAsync = ref.watch(recipesProvider);

    return GlassPage(
      title: l10n.recipesTitle,
      fab: GlowFab(label: l10n.addRecipe, onPressed: _add),
      actions: [
        BarAction(
          icon: _favOnly ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          color: _favOnly ? context.sem.danger : null,
          tooltip: l10n.favorites,
          onTap: () => setState(() => _favOnly = !_favOnly),
        ),
      ],
      header: Padding(
        padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s8),
        child: Column(
          children: [
            GlassSearch(hint: l10n.searchRecipesHint, onChanged: (v) => setState(() => _query = v)),
            const SizedBox(height: 10),
            GlassSegments<String>(
              value: _cuisine,
              onChanged: (v) => setState(() => _cuisine = v),
              items: [
                (value: 'all', label: l10n.cuisineAll),
                (value: 'egyptian_arab', label: l10n.cuisineEgyptian),
                (value: 'western_world', label: l10n.cuisineWestern),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  GlassPill(
                    label: tr(context, 'كل الفئات', 'All categories'),
                    icon: Icons.apps_rounded,
                    filled: _category == null,
                    onTap: () => setState(() => _category = null),
                  ),
                  for (final c in kRecipeCategories) ...[
                    const SizedBox(width: 8),
                    GlassPill(
                      label: c.label(lang),
                      icon: c.icon,
                      filled: _category == c.code,
                      onTap: () => setState(() => _category = _category == c.code ? null : c.code),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final t in kRecipeTagFilters) ...[
                    GlassPill(
                      label: t.label(lang),
                      icon: t.icon,
                      filled: _tag == t.tag,
                      onTap: () => setState(() => _tag = _tag == t.tag ? null : t.tag),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      body: recipesAsync.when(
        loading: () => const SkeletonList(count: 6, itemHeight: 84),
        error: (_, __) => GlassEmpty(icon: LucideIcons.alertCircle, message: l10n.errorGeneric),
        data: (all) {
          final filtered = all.where((r) {
            if (_cuisine != 'all' && r.cuisine != _cuisine) return false;
            if (_favOnly && !r.isFavorite) return false;
            if (_category != null && r.category != _category) return false;
            if (_tag != null && !recipeTags(r.tags).contains(_tag)) return false;
            if (_query.trim().isEmpty) return true;
            return matchesQuery(_query, [
              r.nameAr,
              r.nameEn,
              r.localizedDesc(lang),
              ...r.ingredients.map((i) => i.nameAr),
              ...r.ingredients.map((i) => i.nameEn),
            ]);
          }).toList();

          if (filtered.isEmpty) {
            return GlassEmpty(icon: LucideIcons.bookOpen, message: all.isEmpty ? l10n.noDataYet : ds.nothingFound);
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, 110),
            itemCount: filtered.length + 1,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, idx) {
              if (idx == 0) {
                return ManageHero(
                  icon: LucideIcons.chefHat,
                  label: l10n.recipesTitle,
                  value: '${filtered.length}',
                  stats: [
                    (label: tr(context, 'الكل', 'All'), value: '${all.length}'),
                    (label: l10n.favorites, value: '${all.where((x) => x.isFavorite).length}'),
                  ],
                );
              }
              final r = filtered[idx - 1];
              return Reveal(
                delayMs: (idx.clamp(0, 8)) * 35,
                child: GlassTile(
                  onTap: r.id != null ? () => context.push('/recipes/${r.id}') : null,
                  leading: const IconOrb(icon: LucideIcons.chefHat, size: 50),
                  title: r.localizedName(lang),
                  subtitle: recipeCategoryLabel(r.category, lang),
                  extra: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      StatusTag(label: '${r.totalMinutes} ${l10n.minutesShort}', color: Tk.accent),
                      StatusTag(label: l10n.servingsCount(r.servings), color: Tk.accent),
                      StatusTag(label: formatMoney(r.estimatedCost, context), color: Tk.accent),
                      if (!(ref.watch(allergyCheckerProvider).valueOrNull?.isSafe(r) ?? true))
                        StatusTag(label: '⚠️ ${tr(context, 'حساسية', 'Allergy')}', color: context.sem.danger),
                    ],
                  ),
                  trailing: MiniAction(
                    icon: r.isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    color: r.isFavorite ? context.sem.danger : null,
                    onTap: () async {
                      if (r.id != null) {
                        await ref.read(recipeRepoProvider).toggleFavorite(r.id!);
                        ref.invalidate(recipesProvider);
                      }
                    },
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

class RecipeDetailScreen extends ConsumerStatefulWidget {
  const RecipeDetailScreen({super.key, required this.recipeId});
  final int recipeId;

  @override
  ConsumerState<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends ConsumerState<RecipeDetailScreen> {
  late final Future<Recipe?> _future;
  final Set<int> _doneIngredients = {};
  final Set<int> _doneSteps = {};

  @override
  void initState() {
    super.initState();
    _future = ref.read(recipeRepoProvider).getRecipeDetail(widget.recipeId);
  }

  void _toggle(Set<int> set, int index) {
    setState(() {
      if (!set.remove(index)) set.add(index);
    });
  }

  Widget _ingredientRow(BuildContext context, int index, RecipeIngredient i, String lang, AppL10n l10n) {
    final done = _doneIngredients.contains(index);
    final h = humanize(i.quantity, i.unit);
    final muted = context.sem.mutedText;
    final nameStyle = context.tt.bodyMedium?.copyWith(
      fontWeight: FontWeight.w600,
      color: done ? muted : null,
      decoration: done ? TextDecoration.lineThrough : null,
    );
    final qtyStyle = context.tt.labelLarge?.copyWith(
      color: done ? muted : Tk.accent,
      fontWeight: FontWeight.w800,
      decoration: done ? TextDecoration.lineThrough : null,
    );
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _toggle(_doneIngredients, index),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            Icon(
              done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
              size: 22,
              color: done ? Tk.accent : muted,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(i.localizedName(lang), style: nameStyle)),
            Text('${fmtNum(h.qty)} ${localizedUnit(h.unit, l10n)}', style: qtyStyle),
          ],
        ),
      ),
    );
  }

  Widget _stepCard(BuildContext context, int index, RecipeStep s, String lang) {
    final done = _doneSteps.contains(index);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: () => _toggle(_doneSteps, index),
        child: Opacity(
          opacity: done ? 0.55 : 1,
          child: GlassCard(
            radius: 22,
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Tk.accent,
                  ),
                  child: done
                      ? const Icon(Icons.check_rounded, size: 20, color: Colors.white)
                      : Text('${s.stepNo}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    s.localizedText(lang),
                    style: context.tt.bodyMedium?.copyWith(
                      height: 1.6,
                      decoration: done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final lang = Localizations.localeOf(context).languageCode;

    return FutureBuilder<Recipe?>(
      future: _future,
      builder: (context, snap) {
        if (!snap.hasData) {
          return const GlassPage(title: '', body: SkeletonList(count: 4, itemHeight: 110));
        }
        final r = snap.data!;
        final totalIng = r.ingredients.length;
        final doneIng = _doneIngredients.length;
        final tagPills = <Widget>[
          GlassPill(label: recipeCategoryLabel(r.category, lang), icon: recipeCategoryByCode(r.category)?.icon),
          for (final t in kRecipeTagFilters)
            if (recipeTags(r.tags).contains(t.tag)) GlassPill(label: t.label(lang), icon: t.icon),
        ];
        return GlassPage(
          title: r.localizedName(lang),
          actions: [
            if (r.isUser)
              BarAction(
                icon: LucideIcons.trash2,
                color: context.sem.danger,
                onTap: () async {
                  final router = GoRouter.of(context);
                  await deleteWithUndo(context, ref, 'recipes', widget.recipeId);
                  router.pop();
                },
              ),
          ],
          body: ListView(
            padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s32),
            children: [
              Reveal(
                child: GlassCard(
                  glow: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (r.localizedDesc(lang) != null) ...[
                        Text(r.localizedDesc(lang)!, style: context.tt.bodyLarge?.copyWith(height: 1.55)),
                        const SizedBox(height: Tk.s12),
                      ],
                      Wrap(spacing: 8, runSpacing: 8, children: tagPills),
                      const SizedBox(height: Tk.s16),
                      Row(
                        children: [
                          Expanded(child: _Fact(icon: LucideIcons.clock, label: l10n.prepTime, value: '${r.prepMinutes}${l10n.minutesShort}')),
                          Expanded(child: _Fact(icon: LucideIcons.flame, label: l10n.cookTime, value: '${r.cookMinutes}${l10n.minutesShort}')),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(child: _Fact(icon: LucideIcons.users, label: l10n.servingsCount(r.servings), value: '')),
                          Expanded(child: _Fact(icon: LucideIcons.wallet, label: l10n.estCost, value: formatMoney(r.estimatedCost, context))),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const EstimatedPriceBadge(),
                    ],
                  ),
                ),
              ),
              AllergyWarning(recipe: r),
              const SizedBox(height: Tk.s20),
              GlassSection(l10n.ingredients),
              GlassCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            tr(context, 'تم تجهيز $doneIng من $totalIng (اضغط على المكوّن لشطبه)',
                                '$doneIng of $totalIng ready (tap an ingredient to tick it off)'),
                            style: context.tt.labelMedium?.copyWith(color: context.sem.mutedText),
                          ),
                        ),
                        if (doneIng > 0 || _doneSteps.isNotEmpty)
                          IconButton(
                            tooltip: tr(context, 'إعادة التعيين', 'Reset'),
                            icon: const Icon(Icons.restart_alt_rounded, size: 22),
                            onPressed: () => setState(() {
                              _doneIngredients.clear();
                              _doneSteps.clear();
                            }),
                          ),
                      ],
                    ),
                    GlowBar(value: totalIng == 0 ? 0.0 : doneIng / totalIng, height: 6),
                    const SizedBox(height: 4),
                    for (var idx = 0; idx < r.ingredients.length; idx++) _ingredientRow(context, idx, r.ingredients[idx], lang, l10n),
                  ],
                ),
              ),
              const SizedBox(height: Tk.s20),
              GlassSection(l10n.steps),
              for (var idx = 0; idx < r.steps.length; idx++) _stepCard(context, idx, r.steps[idx], lang),
            ],
          ),
        );
      },
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label, value;
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconOrb(icon: icon, size: 40),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tt.labelSmall?.copyWith(color: context.sem.mutedText)),
              if (value.isNotEmpty)
                Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      ],
    );
  }
}

class SmartCookScreen extends ConsumerStatefulWidget {
  const SmartCookScreen({super.key});

  @override
  ConsumerState<SmartCookScreen> createState() => _SmartCookScreenState();
}

class _SmartCookScreenState extends ConsumerState<SmartCookScreen> {
  final Set<int> _selectedProductIds = {};
  bool _useHomeInventory = true;
  String _productQuery = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final productsAsync = ref.watch(productsProvider);
    final invAsync = ref.watch(inventoryListProvider);
    final recipesAsync = ref.watch(recipesProvider);
    final checker = ref.watch(allergyCheckerProvider).valueOrNull;

    return GlassPage(
      title: l10n.smartCookTitle,
      subtitle: l10n.smartCookSubtitle,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s32),
        children: [
          GlassCard(
            glow: true,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const IconOrb(icon: LucideIcons.package, size: 44),
              title: Text(l10n.useHomeInventory, style: const TextStyle(fontWeight: FontWeight.w800)),
              value: _useHomeInventory,
              onChanged: (v) => setState(() => _useHomeInventory = v),
            ),
          ),
          const SizedBox(height: Tk.s16),
          GlassSearch(
            hint: tr(context, 'ابحث عن مكوّن لإضافته', 'Search an ingredient to add'),
            onChanged: (v) => setState(() => _productQuery = v),
          ),
          const SizedBox(height: Tk.s12),
          productsAsync.when(
            loading: () => const Shimmer(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  SkeletonBox(width: 90, height: 38, radius: 19),
                  SkeletonBox(width: 70, height: 38, radius: 19),
                  SkeletonBox(width: 110, height: 38, radius: 19),
                  SkeletonBox(width: 80, height: 38, radius: 19),
                ],
              ),
            ),
            error: (_, __) => const SizedBox.shrink(),
            data: (prods) => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: prods.where((p) => matchesQuery(_productQuery, [p.nameAr, p.nameEn])).take(40).map((p) {
                final selected = p.id != null && _selectedProductIds.contains(p.id);
                return GestureDetector(
                  onTap: () {
                    if (p.id == null) return;
                    setState(() {
                      if (selected) {
                        _selectedProductIds.remove(p.id!);
                      } else {
                        _selectedProductIds.add(p.id!);
                      }
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: selected ? Tk.accent : Tk.accent.withValues(alpha: 0.07),
                      border: Border.all(color: selected ? Tk.accent : context.sem.softBorder),
                    ),
                    child: Text(
                      p.localizedName(lang),
                      style: context.tt.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: selected ? Colors.white : null,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: Tk.s20),
          recipesAsync.when(
            loading: () => const SkeletonList(count: 3, itemHeight: 90, padding: EdgeInsets.zero),
            error: (_, __) => Text(l10n.errorGeneric),
            data: (recipes) {
              final invItems = _useHomeInventory ? (invAsync.valueOrNull ?? []) : <InventoryItem>[];
              final prods = productsAsync.valueOrNull ?? [];
              final virtualItems = <InventoryItem>[
                ...invItems,
                ..._selectedProductIds.map((pid) {
                  final p = prods.firstWhere((e) => e.id == pid, orElse: () => const Product(nameAr: '', nameEn: '', unit: Unit.kg, createdAt: ''));
                  return InventoryItem(productId: pid, name: p.localizedName(lang), quantity: 100, unit: p.unit);
                }),
              ];
              // Nothing is suggested until the allergies are known.
              if (checker == null) return const SizedBox.shrink();
              final matches = ref.read(recommendationEngineProvider).suggestFromAvailable(
                    recipes: recipes.where(checker.isSafe).toList(),
                    availableItems: virtualItems,
                    householdServings: 4,
                  );
              if (matches.isEmpty) {
                return SizedBox(height: 320, child: GlassEmpty(icon: LucideIcons.chefHat, message: l10n.noDataYet));
              }
              return Column(
                children: matches.map((m) {
                  final share = m.totalIngredients == 0 ? 0.0 : m.availableCount / m.totalIngredients;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GlassTile(
                      onTap: m.recipe.id != null ? () => context.push('/recipes/${m.recipe.id}') : null,
                      leading: const IconOrb(icon: LucideIcons.chefHat, size: 48),
                      title: m.recipe.localizedName(lang),
                      subtitle:
                          '${l10n.availableIngredients}: ${m.availableCount}/${m.totalIngredients} • ${l10n.missingIngredients}: ${m.missingIngredients.length}',
                      extra: GlowBar(value: share, height: 7, color: share >= 0.8 ? Tk.accent : context.sem.warning),
                      trailing: const Icon(LucideIcons.chevronRight, size: 18),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
