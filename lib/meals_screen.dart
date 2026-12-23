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

    return AppPage(
      title: l10n.mealPlannerTitle,
      fab: AppFab(label: l10n.add, onPressed: () => _addMeal(planAsync.valueOrNull?.plan)),
      actions: [
        BarAction(icon: LucideIcons.bookOpen, tooltip: l10n.recipesTitle, onTap: () => context.push('/recipes')),
        BarAction(icon: LucideIcons.chefHat, tooltip: l10n.whatCanICook, onTap: () => context.push('/smart-cook')),
      ],
      header: Padding(
        padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s8),
        child: Column(
          children: [
            AppSegments<String>(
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
              child: AppPill(
                filled: true,
                icon: _generating ? Icons.hourglass_top_rounded : LucideIcons.sparkles,
                label: l10n.generatePlan,
                onTap: _generating ? null : _generatePlan,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  if (ramadan) ...[
                    AppPill(
                      label: tr(context, 'وضع رمضان', 'Ramadan mode'),
                      icon: Icons.nights_stay_rounded,
                      filled: true,
                      onTap: () => context.push('/ramadan'),
                    ),
                    const SizedBox(width: 8),
                  ],
                  for (final c in kRecipeCategories) ...[
                    AppPill(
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
        error: (_, __) => AppEmpty(icon: LucideIcons.alertCircle, message: l10n.errorGeneric),
        data: (data) {
          if (data.items.isEmpty) {
            return AppEmpty(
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
          const order = {'breakfast': 0, 'lunch': 1, 'dinner': 2, 'snack': 3};
          for (final list in grouped.values) {
            list.sort((a, b) => (order[a.mealType] ?? 9).compareTo(order[b.mealType] ?? 9));
          }
          final total = data.items.fold<Money>(Money.zero, (s, i) => s + i.estCost);
          final cookedCount = data.items.where((i) => i.cooked).length;
          final plan = data.plan;
          final periodName = switch (plan?.period) {
            'daily' => l10n.periodDaily,
            'monthly' => l10n.periodMonthly,
            _ => l10n.periodWeekly,
          };
          String dg(Object v) => localizeDigits('$v', lang);

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, 110),
            itemCount: days.length + 1,
            itemBuilder: (context, idx) {
              // First row: the plan at a glance.
              if (idx == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: Tk.s16),
                  child: Reveal(
                    child: HeroCard(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(periodName, style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w900))),
                              if (plan != null) AppChip(label: '${dg(plan.startDate)}  ←  ${dg(plan.endDate)}', icon: LucideIcons.calendarDays),
                            ],
                          ),
                          const SizedBox(height: Tk.s16),
                          Row(
                            children: [
                              Expanded(child: _PlanStat(icon: LucideIcons.wallet, label: tr(context, 'التكلفة التقديرية', 'Estimated cost'), value: formatMoney(total, context))),
                              const SizedBox(width: 10),
                              Expanded(child: _PlanStat(icon: LucideIcons.utensils, label: tr(context, 'عدد الوجبات', 'Meals'), value: dg(data.items.length))),
                            ],
                          ),
                          const SizedBox(height: Tk.s16),
                          Row(
                            children: [
                              Text(tr(context, 'تم طهي ${dg(cookedCount)} من ${dg(data.items.length)}', '$cookedCount of ${data.items.length} cooked'),
                                  style: context.tt.labelLarge?.copyWith(fontWeight: FontWeight.w800)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          AppProgress(value: data.items.isEmpty ? 0 : cookedCount / data.items.length, height: 12, color: context.sem.success),
                        ],
                      ),
                    ),
                  ),
                );
              }
              final day = days[idx - 1];
              final dayItems = grouped[day]!;
              final isToday = day == todayStr;
              final dayCost = dayItems.fold<Money>(Money.zero, (s, i) => s + i.estCost);
              final dayCooked = dayItems.where((i) => i.cooked).length;
              return Reveal(
                delayMs: ((idx - 1).clamp(0, 6)) * 60,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: Tk.s20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(2, 0, 2, 10),
                        child: Row(
                          children: [
                            Container(width: 5, height: 24, decoration: BoxDecoration(color: isToday ? Tk.accent : context.sem.softBorder, borderRadius: BorderRadius.circular(4))),
                            const SizedBox(width: 10),
                            Text(_dayName(day, lang), style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                            const SizedBox(width: 8),
                            Text(dg(day.length >= 10 ? day.substring(5) : day), style: context.tt.labelMedium?.copyWith(color: context.sem.mutedText)),
                            if (isToday) ...[const SizedBox(width: 8), StatusTag(label: ds.today, color: Tk.accent)],
                            const Spacer(),
                            Text('${dg(dayCooked)}/${dg(dayItems.length)}', style: context.tt.labelMedium?.copyWith(color: context.sem.mutedText, fontWeight: FontWeight.w800)),
                            const SizedBox(width: 10),
                            Text(formatMoney(dayCost, context), style: context.tt.labelLarge?.copyWith(fontWeight: FontWeight.w900)),
                          ],
                        ),
                      ),
                      for (final item in dayItems) ...[
                        _MealRow(
                          title: item.displayTitle(lang),
                          typeLabel: _mealTypeLabel(item.mealType, l10n, ramadan),
                          typeIcon: _mealIcon(item.mealType),
                          meta: '${l10n.servingsCount(item.servings)}  •  ${formatMoney(item.estCost, context)}',
                          cooked: item.cooked,
                          today: isToday,
                          allergy: hitsFor(item).isEmpty ? null : '${tr(context, 'حساسية', 'Allergy')}: ${hitsFor(item).map((h) => h.label).join(' • ')}',
                          reason: item.reason,
                          onTap: item.recipeId != null ? () => context.push('/recipes/${item.recipeId}') : null,
                          menu: PopupMenuButton<String>(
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
                        ),
                        const SizedBox(height: 10),
                      ],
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

  /// Weekday name for a yyyy-MM-dd day string.
  String _dayName(String day, String lang) {
    final d = DateTime.tryParse(day);
    if (d == null) return day;
    const ar = ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
    const en = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return (lang == 'ar' ? ar : en)[d.weekday - 1];
  }

  IconData _mealIcon(String t) => switch (t) {
        'breakfast' => Icons.free_breakfast_rounded,
        'lunch' => Icons.lunch_dining_rounded,
        'dinner' => Icons.dinner_dining_rounded,
        _ => Icons.cookie_rounded,
      };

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

/// A figure with an icon and caption, in a solid box.
class _PlanStat extends StatelessWidget {
  const _PlanStat({required this.icon, required this.label, required this.value});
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

/// One planned meal: a coloured meal-type tile, the title, details, and a menu.
class _MealRow extends StatelessWidget {
  const _MealRow({
    required this.title,
    required this.typeLabel,
    required this.typeIcon,
    required this.meta,
    required this.cooked,
    required this.today,
    required this.menu,
    this.allergy,
    this.reason,
    this.onTap,
  });
  final String title;
  final String typeLabel;
  final IconData typeIcon;
  final String meta;
  final bool cooked;
  final bool today;
  final String? allergy;
  final String? reason;
  final VoidCallback? onTap;
  final Widget menu;

  @override
  Widget build(BuildContext context) {
    final sem = context.sem;
    return Opacity(
      opacity: cooked ? 0.72 : 1,
      child: AppCard(
        radius: 22,
        glow: today && !cooked,
        padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
        onTap: onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: cooked ? sem.success : Tk.accent, borderRadius: BorderRadius.circular(16)),
              child: Icon(cooked ? Icons.check_rounded : typeIcon, color: Colors.white, size: 26),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(typeLabel, style: context.tt.labelMedium?.copyWith(color: sem.accentText, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(title, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w900, height: 1.35, decoration: cooked ? TextDecoration.lineThrough : null)),
                  const SizedBox(height: 4),
                  Text(meta, style: context.tt.bodySmall?.copyWith(color: sem.mutedText)),
                  if (allergy != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(color: sem.danger.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.warning_amber_rounded, size: 16, color: sem.danger),
                          const SizedBox(width: 6),
                          Flexible(child: Text(allergy!, style: context.tt.labelMedium?.copyWith(color: sem.danger, fontWeight: FontWeight.w800))),
                        ],
                      ),
                    ),
                  ],
                  if (reason != null && reason!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(reason!, style: context.tt.labelSmall?.copyWith(color: sem.accentText, height: 1.4)),
                  ],
                ],
              ),
            ),
            menu,
          ],
        ),
      ),
    );
  }
}
