import 'package:flutter/material.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/models.dart';
import 'package:tawfeeri/common_widgets.dart';
import 'package:tawfeeri/design_kit.dart';
import 'package:tawfeeri/add_forms.dart';

class ShoppingScreen extends ConsumerWidget {
  const ShoppingScreen({super.key});

  Future<void> _generateFromMealPlan(BuildContext context, WidgetRef ref) async {
    final l10n = AppL10n.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final plan = await ref.read(mealPlanRepoProvider).getActivePlan();
    if (plan == null || plan.id == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.noMealPlanYet)));
      }
      return;
    }
    final planItems = await ref.read(mealPlanRepoProvider).getItemsForPlan(plan.id!);
    final plannedRecipes = <({Recipe recipe, int servings})>[];
    for (final pi in planItems) {
      if (pi.cooked || pi.recipeId == null) continue;
      final detail = await ref.read(recipeRepoProvider).getRecipeDetail(pi.recipeId!);
      if (detail != null) {
        plannedRecipes.add((recipe: detail, servings: pi.servings));
      }
    }
    final inv = await ref.read(inventoryRepoProvider).getAll();
    final needs = await ref.read(shoppingGeneratorProvider).generateFromRecipes(
          plannedRecipes: plannedRecipes,
          inventory: inv,
          lang: lang,
        );
    await ref.read(shoppingRepoProvider).createListWithItems(
          planId: plan.id,
          title: l10n.shoppingTitle,
          items: needs,
        );
    refreshAllData(ref);
  }

  Future<void> _recordPurchase(BuildContext context, WidgetRef ref, List<ShoppingListItem> items) async {
    final l10n = AppL10n.of(context);
    final bought = items.where((i) => i.isBought).toList();
    if (bought.isEmpty) return;
    final total = bought.fold<Money>(Money.zero, (s, i) => s + i.estPrice);
    if (total.minor <= 0) return;

    await ref.read(budgetRepoProvider).saveExpense(
          Expense(
            amount: total,
            categoryCode: 'groceries',
            spentAt: DateTime.now().toUtc().toIso8601String(),
            note: '${l10n.shoppingTitle} (${bought.length})',
          ),
        );
    refreshAllData(ref);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.savedSuccess)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final ds = DS.of(context);
    final shopAsync = ref.watch(activeShoppingListProvider);

    return GlassPage(
      title: l10n.shoppingTitle,
      fab: GlowFab(label: l10n.add, onPressed: () => _addItem(context, ref, shopAsync.valueOrNull?.list)),
      actions: [
        BarAction(
          icon: LucideIcons.scanLine,
          tooltip: l10n.invoiceScannerTitle,
          onTap: () => context.push('/invoice-scanner'),
        ),
        BarAction(
          icon: LucideIcons.share2,
          tooltip: l10n.shareList,
          onTap: () {
            final items = shopAsync.valueOrNull?.items ?? [];
            if (items.isEmpty) return;
            final text = items.map((i) => '- ${i.name}: ${i.quantity} ${localizedUnit(i.unit, l10n)}').join('\n');
            Share.share('${l10n.shoppingTitle}\n$text');
          },
        ),
      ],
      body: shopAsync.when(
        loading: () => const SkeletonList(count: 6, itemHeight: 70),
        error: (_, __) => GlassEmpty(icon: LucideIcons.alertCircle, message: l10n.errorGeneric),
        data: (data) {
          if (data.items.isEmpty) {
            return GlassEmpty(
              icon: LucideIcons.shoppingCart,
              message: l10n.noDataYet,
              actionLabel: l10n.generateFromPlan,
              onAction: () => _generateFromMealPlan(context, ref),
            );
          }

          final boughtCount = data.items.where((i) => i.isBought).length;
          final totalEst = data.items.fold<Money>(Money.zero, (s, i) => s + i.estPrice);
          final progress = data.items.isEmpty ? 0.0 : boughtCount / data.items.length;

          return ListView(
            padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, 110),
            children: [
              Reveal(
                child: GlassCard(
                  glow: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CardEyebrow(l10n.estCost),
                      const SizedBox(height: 4),
                      Text(
                        formatMoney(totalEst, context),
                        style: context.tt.headlineMedium?.copyWith(fontWeight: FontWeight.w800, color: Tk.mint),
                      ),
                      const SizedBox(height: Tk.s12),
                      GlowBar(value: progress),
                      const SizedBox(height: 8),
                      Text(
                        '$boughtCount / ${data.items.length} • ${l10n.bought}',
                        style: context.tt.labelMedium?.copyWith(color: context.sem.mutedText),
                      ),
                      const SizedBox(height: Tk.s16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          GlassPill(
                            label: l10n.generateFromPlan,
                            icon: LucideIcons.sparkles,
                            onTap: () => _generateFromMealPlan(context, ref),
                          ),
                          if (boughtCount > 0)
                            GlassPill(
                              label: l10n.confirmPurchase,
                              icon: LucideIcons.check,
                              filled: true,
                              onTap: () => _recordPurchase(context, ref, data.items),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: Tk.s16),
              GlassSection(ds.itemsInList),
              ...List.generate(data.items.length, (idx) {
                final item = data.items[idx];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Reveal(
                    delayMs: (idx.clamp(0, 8)) * 40,
                    child: GlassTile(
                      onTap: () async {
                        if (item.id == null) return;
                        await ref.read(shoppingRepoProvider).toggleBought(item.id!, !item.isBought);
                        refreshAllData(ref);
                      },
                      leading: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: item.isBought ? Tk.mint : Colors.transparent,
                          border: Border.all(color: item.isBought ? Tk.mint : context.sem.softBorder, width: 2),
                        ),
                        child: item.isBought ? const Icon(LucideIcons.check, size: 18, color: Color(0xFF03211A)) : null,
                      ),
                      title: item.name,
                      subtitle: '${fmtNum(item.quantity)} ${localizedUnit(item.unit, l10n)} • ${formatMoney(item.estPrice, context)}'
                          '${item.suggestedStoreName != null ? ' • ${item.suggestedStoreName}' : ''}',
                      trailing: MiniAction(
                        icon: LucideIcons.trash2,
                        color: context.sem.danger,
                        onTap: () async {
                          if (item.id == null) return;
                          await ref.read(shoppingRepoProvider).deleteItem(item.id!);
                          refreshAllData(ref);
                        },
                      ),
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }

  Future<void> _addItem(BuildContext context, WidgetRef ref, ShoppingList? active) async {
    final l10n = AppL10n.of(context);
    final d = await ShoppingItemForm.show(context);
    if (d == null) return;
    if (active?.id != null) {
      await ref.read(shoppingRepoProvider).addManualItem(
            listId: active!.id!,
            name: d.name,
            quantity: d.quantity,
            unit: d.unit,
            estPrice: d.price,
          );
    } else {
      await ref.read(shoppingRepoProvider).createListWithItems(
        title: l10n.shoppingTitle,
        items: [
          (
            productId: null,
            name: d.name,
            quantity: d.quantity,
            unit: d.unit,
            estPrice: d.price,
            suggestedStoreId: null,
            isManual: true,
          ),
        ],
      );
    }
    refreshAllData(ref);
  }
}
