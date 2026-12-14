import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tawfeeri/add_forms.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:tawfeeri/common_widgets.dart';
import 'package:tawfeeri/design_kit.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:tawfeeri/models.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/units.dart';

class RecipesLibraryScreen extends ConsumerStatefulWidget {
  const RecipesLibraryScreen({super.key});

  @override
  ConsumerState<RecipesLibraryScreen> createState() => _RecipesLibraryScreenState();
}

class _RecipesLibraryScreenState extends ConsumerState<RecipesLibraryScreen> {
  String _query = '';
  String _cuisine = 'all';
  bool _favOnly = false;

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
          ],
        ),
      ),
      body: recipesAsync.when(
        loading: () => const SkeletonList(count: 6, itemHeight: 84),
        error: (_, __) => GlassEmpty(icon: LucideIcons.alertCircle, message: l10n.errorGeneric),
        data: (all) {
          final q = _query.trim().toLowerCase();
          final filtered = all.where((r) {
            if (_cuisine != 'all' && r.cuisine != _cuisine) return false;
            if (_favOnly && !r.isFavorite) return false;
            if (q.isEmpty) return true;
            final nameMatch = r.nameAr.toLowerCase().contains(q) || r.nameEn.toLowerCase().contains(q);
            final ingMatch = r.ingredients.any((i) => i.nameAr.toLowerCase().contains(q) || i.nameEn.toLowerCase().contains(q));
            return nameMatch || ingMatch;
          }).toList();

          if (filtered.isEmpty) {
            return GlassEmpty(icon: LucideIcons.bookOpen, message: all.isEmpty ? l10n.noDataYet : ds.nothingFound);
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, 110),
            itemCount: filtered.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, idx) {
              final r = filtered[idx];
              return Reveal(
                delayMs: (idx.clamp(0, 8)) * 35,
                child: GlassTile(
                  onTap: r.id != null ? () => context.push('/recipes/${r.id}') : null,
                  leading: const IconOrb(icon: LucideIcons.chefHat, size: 50),
                  title: r.localizedName(lang),
                  subtitle: '${r.totalMinutes} ${l10n.minutesShort} • ${l10n.servingsCount(r.servings)} • ${formatMoney(r.estimatedCost, context)}',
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

class RecipeDetailScreen extends ConsumerWidget {
  const RecipeDetailScreen({super.key, required this.recipeId});
  final int recipeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final lang = Localizations.localeOf(context).languageCode;

    return FutureBuilder<Recipe?>(
      future: ref.read(recipeRepoProvider).getRecipeDetail(recipeId),
      builder: (context, snap) {
        if (!snap.hasData) {
          return GlassPage(title: '', body: const SkeletonList(count: 4, itemHeight: 110));
        }
        final r = snap.data!;
        return GlassPage(
          title: r.localizedName(lang),
          actions: [
            if (r.isUser)
              BarAction(
                icon: LucideIcons.trash2,
                color: context.sem.danger,
                onTap: () async {
                  await ref.read(recipeRepoProvider).deleteRecipe(recipeId);
                  ref.invalidate(recipesProvider);
                  if (context.mounted) context.pop();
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
                        const SizedBox(height: Tk.s16),
                      ],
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
              const SizedBox(height: Tk.s20),
              GlassSection(l10n.ingredients),
              GlassCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Column(
                  children: r.ingredients
                      .map((i) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            child: Row(
                              children: [
                                const Icon(LucideIcons.check, size: 18, color: Tk.mint),
                                const SizedBox(width: 10),
                                Expanded(child: Text(i.localizedName(lang), style: context.tt.bodyMedium?.copyWith(fontWeight: FontWeight.w600))),
                                Text('${fmtNum(i.quantity)} ${localizedUnit(i.unit, l10n)}',
                                    style: context.tt.labelLarge?.copyWith(color: Tk.mint, fontWeight: FontWeight.w800)),
                              ],
                            ),
                          ))
                      .toList(),
                ),
              ),
              const SizedBox(height: Tk.s20),
              GlassSection(l10n.steps),
              ...r.steps.map((s) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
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
                              color: Tk.mint,
                              boxShadow: [BoxShadow(color: Tk.mint.withValues(alpha: 0.4), blurRadius: 12, spreadRadius: -2)],
                            ),
                            child: Text('${s.stepNo}', style: const TextStyle(color: Color(0xFF03211A), fontWeight: FontWeight.w800)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: Text(s.localizedText(lang), style: context.tt.bodyMedium?.copyWith(height: 1.6))),
                        ],
                      ),
                    ),
                  )),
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final productsAsync = ref.watch(productsProvider);
    final invAsync = ref.watch(inventoryListProvider);
    final recipesAsync = ref.watch(recipesProvider);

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
              children: prods.take(24).map((p) {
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
                      color: selected ? Tk.mint : Tk.mint.withValues(alpha: 0.07),
                      border: Border.all(color: selected ? Tk.mint : context.sem.softBorder),
                      boxShadow: selected ? [BoxShadow(color: Tk.mint.withValues(alpha: 0.35), blurRadius: 12, spreadRadius: -3)] : null,
                    ),
                    child: Text(
                      p.localizedName(lang),
                      style: context.tt.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: selected ? const Color(0xFF03211A) : null,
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
              final matches = ref.read(recommendationEngineProvider).suggestFromAvailable(
                    recipes: recipes,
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
                      extra: GlowBar(value: share, height: 7, color: share >= 0.8 ? Tk.mint : context.sem.warning),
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
