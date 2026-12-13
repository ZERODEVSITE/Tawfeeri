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

class MealPlannerScreen extends ConsumerStatefulWidget {
  const MealPlannerScreen({super.key});

  @override
  ConsumerState<MealPlannerScreen> createState() => _MealPlannerScreenState();
}

class _MealPlannerScreenState extends ConsumerState<MealPlannerScreen> {
  String _period = 'weekly';
  bool _generating = false;

  Future<void> _generatePlan() async {
    setState(() => _generating = true);
    try {
      final lang = Localizations.localeOf(context).languageCode;
      final recipes = await ref.read(recipeRepoProvider).getRecipes();
      final inventory = await ref.read(inventoryRepoProvider).getAll();
      final prefs = await ref.read(householdRepoProvider).getPreferences();
      final servings = await ref.read(householdRepoProvider).effectiveServings();
      final budgetSum = await ref.read(budgetRepoProvider).getSummary();

      final daysCount = switch (_period) {
        'daily' => 1,
        'monthly' => 30,
        _ => 7,
      };
      final start = DateTime.now();
      final end = start.add(Duration(days: daysCount - 1));

      final items = ref.read(recommendationEngineProvider).generatePlan(
            allRecipes: recipes,
            inventory: inventory,
            householdServings: servings,
            daysCount: daysCount,
            startDateIso: start.toIso8601String().substring(0, 10),
            lang: lang,
            totalPeriodBudget: budgetSum.activeBudget?.amount,
            preferences: prefs,
          );

      await ref.read(mealPlanRepoProvider).createPlanWithItems(
            period: _period,
            startDate: start.toIso8601String().substring(0, 10),
            endDate: end.toIso8601String().substring(0, 10),
            servings: servings,
            items: items
                .map((e) => (
                      recipeId: e.recipeId,
                      customTitle: null,
                      day: e.day,
                      mealType: e.mealType,
                      servings: e.servings,
                      estCost: e.estCost,
                      reason: e.reason,
                    ))
                .toList(),
          );
      refreshAllData(ref);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppL10n.of(context).savedSuccess)));
      }
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  Future<void> _markCooked(MealPlanItem item) async {
    if (item.id == null) return;
    if (item.recipeId != null) {
      final detail = await ref.read(recipeRepoProvider).getRecipeDetail(item.recipeId!);
      if (detail != null) {
        final scale = detail.servings <= 0 ? 1.0 : item.servings / detail.servings;
        await ref.read(inventoryRepoProvider).deductIngredients(detail.ingredients, scale);
      }
    }
    await ref.read(mealPlanRepoProvider).markCooked(item.id!);
    refreshAllData(ref);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final planAsync = ref.watch(activeMealPlanProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.mealPlannerTitle),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.bookOpen),
            tooltip: l10n.recipesTitle,
            onPressed: () => context.push('/recipes'),
          ),
          IconButton(
            icon: const Icon(LucideIcons.chefHat),
            tooltip: l10n.whatCanICook,
            onPressed: () => context.push('/smart-cook'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Tk.s16, Tk.s8, Tk.s16, Tk.s8),
            child: Row(
              children: [
                Expanded(
                  child: SegmentedButton<String>(
                    segments: [
                      ButtonSegment(value: 'daily', label: Text(l10n.periodDaily)),
                      ButtonSegment(value: 'weekly', label: Text(l10n.periodWeekly)),
                      ButtonSegment(value: 'monthly', label: Text(l10n.periodMonthly)),
                    ],
                    selected: {_period},
                    onSelectionChanged: (s) => setState(() => _period = s.first),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Tk.s16, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _generating ? null : _generatePlan,
                    icon: _generating
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(LucideIcons.sparkles, size: 18),
                    label: Text(l10n.generatePlan),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.outlined(
                  tooltip: l10n.addMealManual,
                  onPressed: () => _showAddManualDialog(context, planAsync.valueOrNull?.plan),
                  icon: const Icon(LucideIcons.plus),
                ),
              ],
            ),
          ),
          Expanded(
            child: planAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => Center(child: Text(l10n.errorGeneric)),
              data: (data) {
                if (data.items.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(Tk.s16),
                    child: EmptyStateCard(
                      icon: LucideIcons.calendarDays,
                      message: l10n.noMealPlanYet,
                      actionLabel: l10n.generatePlan,
                      onAction: _generatePlan,
                    ),
                  );
                }

                final grouped = <String, List<MealPlanItem>>{};
                for (final item in data.items) {
                  grouped.putIfAbsent(item.day, () => []).add(item);
                }
                final days = grouped.keys.toList()..sort();

                return ListView.builder(
                  padding: const EdgeInsets.all(Tk.s16),
                  itemCount: days.length,
                  itemBuilder: (context, idx) {
                    final day = days[idx];
                    final dayItems = grouped[day]!;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: Tk.s16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(day, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: context.cs.primary)),
                          const SizedBox(height: 8),
                          Card(
                            child: Column(
                              children: dayItems.map((item) {
                                return ListTile(
                                  leading: Icon(
                                    item.cooked ? LucideIcons.checkCircle2 : LucideIcons.utensils,
                                    color: item.cooked ? context.sem.success : context.cs.primary,
                                  ),
                                  title: Text(item.displayTitle(lang)),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('${_mealTypeLabel(item.mealType, l10n)} • ${l10n.servingsCount(item.servings)} • ${formatMoney(item.estCost, context)}'),
                                      if (item.reason != null && item.reason!.isNotEmpty)
                                        Text(item.reason!, style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText)),
                                    ],
                                  ),
                                  isThreeLine: item.reason != null && item.reason!.isNotEmpty,
                                  onTap: item.recipeId != null ? () => context.push('/recipes/${item.recipeId}') : null,
                                  trailing: PopupMenuButton<String>(
                                    onSelected: (v) async {
                                      if (v == 'cook') {
                                        await _markCooked(item);
                                      } else if (v == 'delete' && item.id != null) {
                                        await ref.read(mealPlanRepoProvider).deleteItem(item.id!);
                                        refreshAllData(ref);
                                      }
                                    },
                                    itemBuilder: (_) => [
                                      if (!item.cooked)
                                        PopupMenuItem(value: 'cook', child: Text(l10n.markCooked)),
                                      PopupMenuItem(value: 'delete', child: Text(l10n.delete)),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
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

  String _mealTypeLabel(String t, AppL10n l10n) => switch (t) {
        'breakfast' => l10n.mealBreakfast,
        'lunch' => l10n.mealLunch,
        'dinner' => l10n.mealDinner,
        _ => l10n.mealSnack,
      };

  Future<void> _showAddManualDialog(BuildContext context, MealPlan? activePlan) async {
    final l10n = AppL10n.of(context);
    final titleCtrl = TextEditingController();
    String mealType = 'lunch';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(l10n.addMealManual),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleCtrl, decoration: InputDecoration(labelText: l10n.productName)),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: mealType,
                items: [
                  DropdownMenuItem(value: 'breakfast', child: Text(l10n.mealBreakfast)),
                  DropdownMenuItem(value: 'lunch', child: Text(l10n.mealLunch)),
                  DropdownMenuItem(value: 'dinner', child: Text(l10n.mealDinner)),
                  DropdownMenuItem(value: 'snack', child: Text(l10n.mealSnack)),
                ],
                onChanged: (v) => setS(() => mealType = v ?? 'lunch'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.save)),
          ],
        ),
      ),
    );

    if (ok == true && titleCtrl.text.trim().isNotEmpty) {
      final today = DateTime.now().toIso8601String().substring(0, 10);
      if (activePlan?.id != null) {
        await ref.read(mealPlanRepoProvider).addManualItem(
              planId: activePlan!.id!,
              customTitle: titleCtrl.text.trim(),
              day: today,
              mealType: mealType,
              servings: activePlan.servings,
            );
      } else {
        await ref.read(mealPlanRepoProvider).createPlanWithItems(
          period: 'daily',
          startDate: today,
          endDate: today,
          servings: 4,
          items: [
            (
              recipeId: null,
              customTitle: titleCtrl.text.trim(),
              day: today,
              mealType: mealType,
              servings: 4,
              estCost: Money.zero,
              reason: null,
            ),
          ],
        );
      }
      refreshAllData(ref);
    }
  }
}
