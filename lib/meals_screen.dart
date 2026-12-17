import 'package:flutter/material.dart';
import 'package:tawfeeri/undo.dart';
import 'package:tawfeeri/allergy_widgets.dart';
import 'package:tawfeeri/allergy.dart';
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
import 'package:tawfeeri/add_forms.dart';
import 'package:tawfeeri/recipe_categories.dart';
import 'package:tawfeeri/tr.dart';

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
            ramadanMode: ref.read(settingsControllerProvider).ramadanMode,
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
        final daysWithGaps = items.length < daysCount * 3;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(daysWithGaps
              ? tr(context, 'بعض الوجبات تُركت فارغة: لا توجد وصفة آمنة من الحساسية',
                  'Some meals were left empty: no allergy-safe recipe')
              : AppL10n.of(context).savedSuccess),
        ));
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
    final ds = DS.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final planAsync = ref.watch(activeMealPlanProvider);
    final ramadan = ref.watch(settingsControllerProvider).ramadanMode;
    final todayStr = DateTime.now().toIso8601String().substring(0, 10);
    final checker = ref.watch(allergyCheckerProvider).valueOrNull;
    final recipeById = {for (final r in ref.watch(recipesProvider).valueOrNull ?? const <Recipe>[]) r.id: r};
    List<AllergyHit> hitsFor(MealPlanItem m) {
      final recipe = recipeById[m.recipeId];
      if (checker == null) return const [];
      return recipe != null ? checker.checkRecipe(recipe) : checker.check([m.customTitle]);
    }

    return GlassPage(
      title: l10n.mealPlannerTitle,
      fab: GlowFab(label: l10n.add, onPressed: () => _addMeal(planAsync.valueOrNull?.plan)),
      actions: [
        BarAction(icon: LucideIcons.bookOpen, tooltip: l10n.recipesTitle, onTap: () => context.push('/recipes')),
        BarAction(icon: LucideIcons.chefHat, tooltip: l10n.whatCanICook, onTap: () => context.push('/smart-cook')),
      ],
      header: Padding(
        padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s8),
        child: Column(
          children: [
            GlassSegments<String>(
              value: _period,
              onChanged: (v) => setState(() => _period = v),
              items: [
                (value: 'daily', label: l10n.periodDaily),
                (value: 'weekly', label: l10n.periodWeekly),
                (value: 'monthly', label: l10n.periodMonthly),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _generating ? null : _generatePlan,
                style: FilledButton.styleFrom(
                  backgroundColor: Tk.mint,
                  foregroundColor: const Color(0xFF03211A),
                  minimumSize: const Size(64, 54),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
                icon: _generating
                    ? const Shimmer(child: SkeletonBox(width: 18, height: 18, radius: 9))
                    : const Icon(LucideIcons.sparkles, size: 20),
                label: Text(l10n.generatePlan, style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  if (ramadan) ...[
                    GlassPill(
                      label: tr(context, 'وضع رمضان', 'Ramadan mode'),
                      icon: Icons.nights_stay_rounded,
                      filled: true,
                      onTap: () => context.push('/ramadan'),
                    ),
                    const SizedBox(width: 8),
                  ],
                  for (final c in kRecipeCategories) ...[
                    GlassPill(
                      label: c.label(lang),
                      icon: c.icon,
                      onTap: () => context.push('/recipes?cat=${c.code}'),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      body: planAsync.when(
        loading: () => const SkeletonList(count: 5, itemHeight: 92),
        error: (_, __) => GlassEmpty(icon: LucideIcons.alertCircle, message: l10n.errorGeneric),
        data: (data) {
          if (data.items.isEmpty) {
            return GlassEmpty(
              icon: LucideIcons.calendarDays,
              message: l10n.noMealPlanYet,
              actionLabel: l10n.generatePlan,
              onAction: _generatePlan,
            );
          }

          final grouped = <String, List<MealPlanItem>>{};
          for (final item in data.items) {
            grouped.putIfAbsent(item.day, () => []).add(item);
          }
          final days = grouped.keys.toList()..sort();

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, 110),
            itemCount: days.length,
            itemBuilder: (context, idx) {
              final day = days[idx];
              final dayItems = grouped[day]!;
              final isToday = day == todayStr;
              final dayCost = dayItems.fold<Money>(Money.zero, (s, i) => s + i.estCost);
              return Reveal(
                delayMs: (idx.clamp(0, 6)) * 60,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: Tk.s16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                        child: Row(
                          children: [
                            Text(day, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800, color: isToday ? Tk.mint : null)),
                            if (isToday) ...[const SizedBox(width: 8), StatusTag(label: ds.today, color: Tk.mint)],
                            const Spacer(),
                            Text(formatMoney(dayCost, context), style: context.tt.labelMedium?.copyWith(color: context.sem.mutedText)),
                          ],
                        ),
                      ),
                      GlassCard(
                        glow: isToday,
                        radius: 24,
                        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
                        child: Column(
                          children: dayItems.map((item) {
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                              leading: IconOrb(
                                icon: item.cooked ? LucideIcons.checkCircle2 : LucideIcons.utensils,
                                size: 44,
                                color: item.cooked ? context.sem.success : Tk.mint,
                              ),
                              title: Text(item.displayTitle(lang), style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${_mealTypeLabel(item.mealType, l10n, ramadan)} • ${l10n.servingsCount(item.servings)} • ${formatMoney(item.estCost, context)}',
                                    style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText),
                                  ),
                                  if (hitsFor(item).isNotEmpty)
                                    Text(
                                      '⚠️ ${tr(context, 'حساسية', 'Allergy')}: ${hitsFor(item).map((h) => h.label).join(' • ')}',
                                      style: context.tt.labelMedium?.copyWith(color: context.sem.danger, fontWeight: FontWeight.w800),
                                    ),
                                  if (item.reason != null && item.reason!.isNotEmpty)
                                    Text(item.reason!, style: context.tt.labelSmall?.copyWith(color: Tk.mint.withValues(alpha: 0.85))),
                                ],
                              ),
                              onTap: item.recipeId != null ? () => context.push('/recipes/${item.recipeId}') : null,
                              trailing: PopupMenuButton<String>(
                                icon: Icon(LucideIcons.moreVertical, color: context.sem.mutedText),
                                onSelected: (v) async {
                                  if (v == 'cook') {
                                    await _markCooked(item);
                                  } else if (v == 'delete' && item.id != null) {
                                    await deleteWithUndo(context, ref, 'meal_plan_items', item.id!);
                                  }
                                },
                                itemBuilder: (_) => [
                                  if (!item.cooked) PopupMenuItem(value: 'cook', child: Text(l10n.markCooked)),
                                  PopupMenuItem(value: 'delete', child: Text(l10n.delete)),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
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

  String _mealTypeLabel(String t, AppL10n l10n, bool ramadan) {
    if (ramadan) {
      switch (t) {
        case 'dinner':
          return tr(context, 'إفطار', 'Iftar');
        case 'breakfast':
          return tr(context, 'سحور', 'Suhoor');
        case 'snack':
          return tr(context, 'حلو وفاصل', 'Sweets');
      }
    }
    return switch (t) {
      'breakfast' => l10n.mealBreakfast,
      'lunch' => l10n.mealLunch,
      'dinner' => l10n.mealDinner,
      _ => l10n.mealSnack,
    };
  }

  Future<void> _addMeal(MealPlan? activePlan) async {
    final d = await MealForm.show(context, defaultServings: activePlan?.servings ?? 4);
    if (d == null || !mounted) return;
    final checker = await ref.read(allergyCheckerProvider.future);
    final recipe = d.recipeId == null ? null : await ref.read(recipeRepoProvider).getRecipeDetail(d.recipeId!);
    final hits = recipe != null ? checker.checkRecipe(recipe) : checker.check([d.title]);
    if (!mounted || (hits.isNotEmpty && !await confirmAllergy(context, hits))) return;
    if (activePlan?.id != null) {
      await ref.read(mealPlanRepoProvider).addManualItem(
            planId: activePlan!.id!,
            recipeId: d.recipeId,
            customTitle: d.recipeId == null ? d.title : null,
            day: d.day,
            mealType: d.mealType,
            servings: d.servings,
            estCost: d.cost,
          );
    } else {
      await ref.read(mealPlanRepoProvider).createPlanWithItems(
        period: 'daily',
        startDate: d.day,
        endDate: d.day,
        servings: d.servings,
        items: [
          (
            recipeId: d.recipeId,
            customTitle: d.recipeId == null ? d.title : null,
            day: d.day,
            mealType: d.mealType,
            servings: d.servings,
            estCost: d.cost,
            reason: null,
          ),
        ],
      );
    }
    refreshAllData(ref);
  }
}
