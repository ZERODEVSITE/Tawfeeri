import 'package:flutter/material.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/units.dart';
import 'package:tawfeeri/models.dart';
import 'package:tawfeeri/common_widgets.dart';

class RecipesLibraryScreen extends ConsumerStatefulWidget {
  const RecipesLibraryScreen({super.key});

  @override
  ConsumerState<RecipesLibraryScreen> createState() => _RecipesLibraryScreenState();
}

class _RecipesLibraryScreenState extends ConsumerState<RecipesLibraryScreen> {
  String _query = '';
  String _cuisine = 'all';
  bool _favOnly = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final recipesAsync = ref.watch(recipesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.recipesTitle),
        actions: [
          IconButton(
            icon: Icon(_favOnly ? Icons.favorite : Icons.favorite_border, color: _favOnly ? context.sem.danger : null),
            tooltip: l10n.favorites,
            onPressed: () => setState(() => _favOnly = !_favOnly),
          ),
          IconButton(
            icon: const Icon(LucideIcons.plus),
            tooltip: l10n.addRecipe,
            onPressed: () => _showAddRecipeDialog(context),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(Tk.s16),
            child: Column(
              children: [
                TextField(
                  decoration: InputDecoration(
                    hintText: l10n.searchRecipesHint,
                    prefixIcon: const Icon(LucideIcons.search, size: 18),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
                const SizedBox(height: 10),
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment(value: 'all', label: Text(l10n.cuisineAll)),
                    ButtonSegment(value: 'egyptian_arab', label: Text(l10n.cuisineEgyptian)),
                    ButtonSegment(value: 'western_world', label: Text(l10n.cuisineWestern)),
                  ],
                  selected: {_cuisine},
                  onSelectionChanged: (s) => setState(() => _cuisine = s.first),
                ),
              ],
            ),
          ),
          Expanded(
            child: recipesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => Center(child: Text(l10n.errorGeneric)),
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
                  return Padding(
                    padding: const EdgeInsets.all(Tk.s16),
                    child: EmptyStateCard(icon: LucideIcons.bookOpen, message: l10n.noDataYet),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(Tk.s16, 0, Tk.s16, Tk.s24),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, idx) {
                    final r = filtered[idx];
                    return Card(
                      child: ListTile(
                        title: Text(r.localizedName(lang), style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                          '${r.totalMinutes} ${l10n.minutesShort} • ${l10n.servingsCount(r.servings)} • ${formatMoney(r.estimatedCost, context)}',
                        ),
                        trailing: IconButton(
                          icon: Icon(r.isFavorite ? Icons.favorite : Icons.favorite_border, color: r.isFavorite ? context.sem.danger : null),
                          onPressed: () async {
                            if (r.id != null) {
                              await ref.read(recipeRepoProvider).toggleFavorite(r.id!);
                              ref.invalidate(recipesProvider);
                            }
                          },
                        ),
                        onTap: r.id != null ? () => context.push('/recipes/${r.id}') : null,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddRecipeDialog(BuildContext context) async {
    final l10n = AppL10n.of(context);
    final arCtrl = TextEditingController();
    final enCtrl = TextEditingController();
    final ingCtrl = TextEditingController();
    final stepCtrl = TextEditingController();
    String cuisine = 'egyptian_arab';
    final formKey = GlobalKey<FormState>();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(l10n.addRecipe),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: arCtrl,
                    decoration: InputDecoration(labelText: l10n.nameAr),
                    validator: (v) => (v == null || v.trim().isEmpty) ? l10n.requiredField : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: enCtrl,
                    decoration: InputDecoration(labelText: l10n.nameEn),
                    validator: (v) => (v == null || v.trim().isEmpty) ? l10n.requiredField : null,
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: cuisine,
                    items: [
                      DropdownMenuItem(value: 'egyptian_arab', child: Text(l10n.cuisineEgyptian)),
                      DropdownMenuItem(value: 'western_world', child: Text(l10n.cuisineWestern)),
                    ],
                    onChanged: (v) => setS(() => cuisine = v ?? 'egyptian_arab'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: ingCtrl,
                    decoration: InputDecoration(labelText: l10n.ingredients),
                    validator: (v) => (v == null || v.trim().isEmpty) ? l10n.requiredField : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: stepCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(labelText: l10n.steps),
                    validator: (v) => (v == null || v.trim().isEmpty) ? l10n.requiredField : null,
                  ),
                ],
              ),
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
      ),
    );

    if (ok == true) {
      await ref.read(recipeRepoProvider).saveRecipe(
            nameAr: arCtrl.text.trim(),
            nameEn: enCtrl.text.trim(),
            category: 'lunch',
            cuisine: cuisine,
            prepMinutes: 15,
            cookMinutes: 25,
            difficulty: 'easy',
            servings: 4,
            ingredients: [(nameAr: ingCtrl.text.trim(), nameEn: ingCtrl.text.trim(), quantity: 1, unit: Unit.piece, productId: null)],
            steps: [(textAr: stepCtrl.text.trim(), textEn: stepCtrl.text.trim())],
          );
      ref.invalidate(recipesProvider);
    }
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
          return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));
        }
        final r = snap.data!;
        return Scaffold(
          appBar: AppBar(
            title: Text(r.localizedName(lang)),
            actions: [
              if (r.isUser)
                IconButton(
                  icon: const Icon(LucideIcons.trash2),
                  onPressed: () async {
                    await ref.read(recipeRepoProvider).deleteRecipe(recipeId);
                    ref.invalidate(recipesProvider);
                    if (context.mounted) context.pop();
                  },
                ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(Tk.s16),
            children: [
              if (r.localizedDesc(lang) != null) ...[
                Text(r.localizedDesc(lang)!, style: context.tt.bodyLarge),
                const SizedBox(height: Tk.s12),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Chip(avatar: const Icon(LucideIcons.clock, size: 16), label: Text('${l10n.prepTime}: ${r.prepMinutes}${l10n.minutesShort}')),
                  Chip(avatar: const Icon(LucideIcons.flame, size: 16), label: Text('${l10n.cookTime}: ${r.cookMinutes}${l10n.minutesShort}')),
                  Chip(avatar: const Icon(LucideIcons.users, size: 16), label: Text(l10n.servingsCount(r.servings))),
                  Chip(avatar: const Icon(LucideIcons.wallet, size: 16), label: Text(formatMoney(r.estimatedCost, context))),
                ],
              ),
              const SizedBox(height: 8),
              const Align(alignment: AlignmentDirectional.centerStart, child: EstimatedPriceBadge()),
              const SizedBox(height: Tk.s20),
              SectionHeader(title: l10n.ingredients),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: r.ingredients
                      .map((i) => ListTile(
                            leading: Icon(LucideIcons.check, size: 18, color: context.cs.primary),
                            title: Text(i.localizedName(lang)),
                            trailing: Text('${i.quantity} ${localizedUnit(i.unit, l10n)}', style: context.tt.labelLarge),
                          ))
                      .toList(),
                ),
              ),
              const SizedBox(height: Tk.s20),
              SectionHeader(title: l10n.steps),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: r.steps
                      .map((s) => ListTile(
                            leading: CircleAvatar(
                              radius: 14,
                              backgroundColor: context.cs.primary,
                              foregroundColor: context.cs.onPrimary,
                              child: Text('${s.stepNo}', style: const TextStyle(fontSize: 12)),
                            ),
                            title: Text(s.localizedText(lang)),
                          ))
                      .toList(),
                ),
              ),
            ],
          ),
        );
      },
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

    return Scaffold(
      appBar: AppBar(title: Text(l10n.smartCookTitle)),
      body: ListView(
        padding: const EdgeInsets.all(Tk.s16),
        children: [
          Text(l10n.smartCookSubtitle, style: context.tt.bodyMedium?.copyWith(color: context.sem.mutedText)),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.useHomeInventory),
            value: _useHomeInventory,
            onChanged: (v) => setState(() => _useHomeInventory = v),
          ),
          productsAsync.when(
            loading: () => const LinearProgressIndicator(),
            error: (_, __) => const SizedBox.shrink(),
            data: (prods) => Wrap(
              spacing: 8,
              runSpacing: 6,
              children: prods.take(20).map((p) {
                final selected = p.id != null && _selectedProductIds.contains(p.id);
                return FilterChip(
                  label: Text(p.localizedName(lang)),
                  selected: selected,
                  onSelected: (v) {
                    if (p.id == null) return;
                    setState(() {
                      if (v) {
                        _selectedProductIds.add(p.id!);
                      } else {
                        _selectedProductIds.remove(p.id!);
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: Tk.s20),
          recipesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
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
                return EmptyStateCard(icon: LucideIcons.chefHat, message: l10n.noDataYet);
              }
              return Column(
                children: matches.map((m) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: ListTile(
                        title: Text(m.recipe.localizedName(lang), style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                          '${l10n.availableIngredients}: ${m.availableCount}/${m.totalIngredients} • ${l10n.missingIngredients}: ${m.missingIngredients.length}',
                        ),
                        trailing: const Icon(LucideIcons.chevronRight),
                        onTap: m.recipe.id != null ? () => context.push('/recipes/${m.recipe.id}') : null,
                      ),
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
