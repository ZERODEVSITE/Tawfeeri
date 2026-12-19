import 'package:flutter/material.dart';
import 'package:tawfeeri/design_kit.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tawfeeri/allergy.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:tawfeeri/models.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/tr.dart';

/// Red card on a recipe that conflicts with a family member's allergy.
class AllergyWarning extends ConsumerWidget {
  const AllergyWarning({super.key, required this.recipe});
  final Recipe recipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hits = ref.watch(allergyCheckerProvider).valueOrNull?.checkRecipe(recipe) ?? const <AllergyHit>[];
    if (hits.isEmpty) return const SizedBox.shrink();
    final color = context.sem.danger;
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: glassFill(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color, width: 1.6),
      ),
      child: Text(
        '${tr(context, 'تحذير حساسية', 'Allergy warning')}\n${hits.map((h) => h.label).join('\n')}',
        style: context.tt.titleSmall?.copyWith(color: color, fontWeight: FontWeight.w800, height: 1.5),
      ),
    );
  }
}

/// True when a planned meal conflicts with a recorded allergy.
bool unsafeMeal(WidgetRef ref, MealPlanItem meal) {
  final checker = ref.watch(allergyCheckerProvider).valueOrNull;
  if (checker == null) return false;
  for (final r in ref.watch(recipesProvider).valueOrNull ?? const <Recipe>[]) {
    if (r.id == meal.recipeId) return !checker.isSafe(r);
  }
  return checker.check([meal.customTitle]).isNotEmpty;
}

/// Asks before a conflicting meal is added by hand.
Future<bool> confirmAllergy(BuildContext context, List<AllergyHit> hits) async {
  final l10n = AppL10n.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(tr(ctx, 'تحذير حساسية', 'Allergy warning')),
      content: Text(hits.map((h) => h.label).join('\n')),
      actions: [
        TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(l10n.cancel)),
        TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(tr(ctx, 'أضف رغم ذلك', 'Add anyway'))),
      ],
    ),
  );
  return ok ?? false;
}
