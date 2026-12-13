import 'package:flutter/material.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/units.dart';
import 'package:tawfeeri/models.dart';
import 'package:tawfeeri/common_widgets.dart';

class BudgetScreen extends ConsumerWidget {
  const BudgetScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final sumAsync = ref.watch(budgetSummaryProvider);
    final expAsync = ref.watch(expensesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.budgetTitle),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.slidersHorizontal),
            tooltip: l10n.setBudgetNow,
            onPressed: () => _showSetBudgetDialog(context, ref, sumAsync.valueOrNull?.activeBudget),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showExpenseDialog(context, ref),
        child: const Icon(LucideIcons.plus),
      ),
      body: ListView(
        padding: const EdgeInsets.all(Tk.s16),
        children: [
          sumAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => Text(l10n.errorGeneric),
            data: (sum) => Card(
              child: Padding(
                padding: const EdgeInsets.all(Tk.s16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(l10n.currentBudget, style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                        const Spacer(),
                        TextButton(
                          onPressed: () => _showSetBudgetDialog(context, ref, sum.activeBudget),
                          child: Text(l10n.edit),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _Stat(
                            label: l10n.budgetAmount,
                            value: sum.activeBudget != null ? formatMoney(sum.activeBudget!.amount, context) : '-',
                          ),
                        ),
                        Expanded(child: _Stat(label: l10n.spentSoFar, value: formatMoney(sum.spentInPeriod, context))),
                        Expanded(
                          child: _Stat(
                            label: l10n.remainingBudget,
                            value: formatMoney(sum.remaining, context),
                            color: sum.isExceeded ? context.sem.danger : context.sem.success,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    Row(
                      children: [
                        Expanded(child: _Stat(label: l10n.avgDailySpend, value: formatMoney(sum.avgDailySpend, context))),
                        Expanded(child: _Stat(label: l10n.weeklySpend, value: formatMoney(sum.weeklySpend, context))),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: Tk.s20),
          SectionHeader(title: l10n.analyticsTitle),
          const SizedBox(height: 8),
          expAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => Text(l10n.errorGeneric),
            data: (expenses) {
              if (expenses.isEmpty) {
                return EmptyStateCard(
                  icon: LucideIcons.receipt,
                  message: l10n.noDataYet,
                  actionLabel: l10n.addExpense,
                  onAction: () => _showExpenseDialog(context, ref),
                );
              }
              return Card(
                child: Column(
                  children: expenses.map((e) {
                    return ListTile(
                      leading: Icon(LucideIcons.receipt, color: context.cs.primary),
                      title: Text(formatMoney(e.amount, context), style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                      subtitle: Text('${e.spentAt.substring(0, 10)}${e.note != null ? ' • ${e.note}' : ''}'),
                      trailing: IconButton(
                        icon: const Icon(LucideIcons.trash2, size: 18),
                        onPressed: () async {
                          if (e.id == null) return;
                          await ref.read(budgetRepoProvider).deleteExpense(e.id!);
                          refreshAllData(ref);
                        },
                      ),
                    );
                  }).toList(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _showSetBudgetDialog(BuildContext context, WidgetRef ref, Budget? current) async {
    final l10n = AppL10n.of(context);
    final amountCtrl = TextEditingController(text: current != null ? current.amount.major.toString() : '');
    String period = current?.period ?? 'monthly';
    final formKey = GlobalKey<FormState>();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(l10n.setBudgetNow),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: period,
                  items: [
                    DropdownMenuItem(value: 'daily', child: Text(l10n.periodDaily)),
                    DropdownMenuItem(value: 'weekly', child: Text(l10n.periodWeekly)),
                    DropdownMenuItem(value: 'monthly', child: Text(l10n.periodMonthly)),
                  ],
                  onChanged: (v) => setS(() => period = v ?? 'monthly'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: l10n.budgetAmount),
                  validator: (v) => Money.tryParse(v ?? '') == null ? l10n.invalidNumber : null,
                ),
              ],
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
      final m = Money.tryParse(amountCtrl.text)!;
      await ref.read(budgetRepoProvider).setBudget(
            Budget(
              period: period,
              amount: m,
              startDate: DateTime.now().toIso8601String().substring(0, 10),
              isActive: true,
            ),
          );
      refreshAllData(ref);
    }
  }

  Future<void> _showExpenseDialog(BuildContext context, WidgetRef ref) async {
    final l10n = AppL10n.of(context);
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.addExpense),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: l10n.expenseAmount),
                validator: (v) => Money.tryParse(v ?? '') == null ? l10n.invalidNumber : null,
              ),
              const SizedBox(height: 10),
              TextFormField(controller: noteCtrl, decoration: InputDecoration(labelText: l10n.expenseNote)),
            ],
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
    );

    if (ok == true) {
      final m = Money.tryParse(amountCtrl.text)!;
      if (m.minor > 0) {
        await ref.read(budgetRepoProvider).saveExpense(
              Expense(
                amount: m,
                categoryCode: 'groceries',
                spentAt: DateTime.now().toUtc().toIso8601String(),
                note: noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim(),
              ),
            );
        refreshAllData(ref);
      }
    }
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.color});
  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.tt.labelSmall?.copyWith(color: context.sem.mutedText)),
        const SizedBox(height: 2),
        Text(value, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: color)),
      ],
    );
  }
}

class StoresScreen extends ConsumerWidget {
  const StoresScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final storesAsync = ref.watch(storesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.storesTitle)),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showStoreDialog(context, ref),
        child: const Icon(LucideIcons.plus),
      ),
      body: storesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(child: Text(l10n.errorGeneric)),
        data: (stores) {
          if (stores.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(Tk.s16),
              child: EmptyStateCard(
                icon: LucideIcons.store,
                message: l10n.noDataYet,
                actionLabel: l10n.addStore,
                onAction: () => _showStoreDialog(context, ref),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(Tk.s16),
            itemCount: stores.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, idx) {
              final s = stores[idx];
              return Card(
                child: ListTile(
                  leading: Icon(LucideIcons.store, color: context.cs.primary),
                  title: Text(s.name, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                  subtitle: Text('${_storeTypeLabel(s.type, l10n)}${s.area != null ? ' • ${s.area}' : ''}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(s.isFavorite ? Icons.star : Icons.star_border, color: s.isFavorite ? context.sem.gold : null),
                        onPressed: () async {
                          if (s.id == null) return;
                          await ref.read(storeProductRepoProvider).toggleFavoriteStore(s.id!, !s.isFavorite);
                          refreshAllData(ref);
                        },
                      ),
                      IconButton(
                        icon: const Icon(LucideIcons.trash2, size: 18),
                        onPressed: () async {
                          if (s.id == null) return;
                          await ref.read(storeProductRepoProvider).deleteStore(s.id!);
                          refreshAllData(ref);
                        },
                      ),
                    ],
                  ),
                  onTap: () => _showStoreDialog(context, ref, existing: s),
                ),
              );
            },
          );
        },
      ),
    );
  }

  String _storeTypeLabel(String t, AppL10n l10n) => switch (t) {
        'supermarket' => l10n.storeSupermarket,
        'grocery' => l10n.storeGrocery,
        'produce' => l10n.storeProduce,
        'butcher' => l10n.storeButcher,
        'poultry' => l10n.storePoultry,
        'fish' => l10n.storeFish,
        'bakery' => l10n.storeBakery,
        _ => t,
      };

  Future<void> _showStoreDialog(BuildContext context, WidgetRef ref, {Store? existing}) async {
    final l10n = AppL10n.of(context);
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final areaCtrl = TextEditingController(text: existing?.area ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final feeCtrl = TextEditingController(text: existing?.deliveryFee != null ? existing!.deliveryFee!.major.toString() : '');
    String type = existing?.type ?? 'supermarket';
    bool delivers = existing?.delivers ?? false;
    final formKey = GlobalKey<FormState>();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(existing == null ? l10n.addStore : l10n.editStore),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    decoration: InputDecoration(labelText: l10n.storeName),
                    validator: (v) => (v == null || v.trim().isEmpty) ? l10n.requiredField : null,
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: type,
                    items: [
                      DropdownMenuItem(value: 'supermarket', child: Text(l10n.storeSupermarket)),
                      DropdownMenuItem(value: 'grocery', child: Text(l10n.storeGrocery)),
                      DropdownMenuItem(value: 'produce', child: Text(l10n.storeProduce)),
                      DropdownMenuItem(value: 'butcher', child: Text(l10n.storeButcher)),
                      DropdownMenuItem(value: 'poultry', child: Text(l10n.storePoultry)),
                      DropdownMenuItem(value: 'fish', child: Text(l10n.storeFish)),
                      DropdownMenuItem(value: 'bakery', child: Text(l10n.storeBakery)),
                    ],
                    onChanged: (v) => setS(() => type = v ?? 'supermarket'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(controller: areaCtrl, decoration: InputDecoration(labelText: l10n.storeArea)),
                  const SizedBox(height: 10),
                  TextFormField(controller: phoneCtrl, decoration: InputDecoration(labelText: l10n.storePhone)),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.delivers),
                    value: delivers,
                    onChanged: (v) => setS(() => delivers = v),
                  ),
                  if (delivers)
                    TextFormField(
                      controller: feeCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(labelText: l10n.deliveryFee),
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
      await ref.read(storeProductRepoProvider).saveStore(
            Store(
              id: existing?.id,
              name: nameCtrl.text.trim(),
              type: type,
              area: areaCtrl.text.trim().isEmpty ? null : areaCtrl.text.trim(),
              phone: phoneCtrl.text.trim().isEmpty ? null : phoneCtrl.text.trim(),
              delivers: delivers,
              deliveryFee: Money.tryParse(feeCtrl.text),
              isFavorite: existing?.isFavorite ?? false,
              createdAt: existing?.createdAt ?? DateTime.now().toUtc().toIso8601String(),
            ),
          );
      refreshAllData(ref);
    }
  }
}

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final prodsAsync = ref.watch(productsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.productsTitle)),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddProductDialog(context),
        child: const Icon(LucideIcons.plus),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(Tk.s16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  decoration: InputDecoration(hintText: l10n.search, prefixIcon: const Icon(LucideIcons.search, size: 18)),
                  onChanged: (v) => setState(() => _query = v),
                ),
                const SizedBox(height: 8),
                const EstimatedPriceBadge(),
              ],
            ),
          ),
          Expanded(
            child: prodsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => Center(child: Text(l10n.errorGeneric)),
              data: (all) {
                final q = _query.trim().toLowerCase();
                final items = q.isEmpty
                    ? all
                    : all.where((p) => p.nameAr.toLowerCase().contains(q) || p.nameEn.toLowerCase().contains(q)).toList();

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(Tk.s16, 0, Tk.s16, 80),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, idx) {
                    final p = items[idx];
                    return Card(
                      child: ListTile(
                        title: Text(p.localizedName(lang), style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                        subtitle: Text(localizedUnit(p.unit, l10n)),
                        trailing: Text(
                          p.defaultPrice != null ? formatMoney(p.defaultPrice!, context) : '-',
                          style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: context.cs.primary),
                        ),
                        onTap: () => _showEditPriceDialog(context, p),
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

  Future<void> _showEditPriceDialog(BuildContext context, Product p) async {
    final l10n = AppL10n.of(context);
    final ctrl = TextEditingController(text: p.defaultPrice != null ? p.defaultPrice!.major.toString() : '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.defaultEstPrice),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: l10n.budgetAmount),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.save)),
        ],
      ),
    );
    if (ok == true && p.id != null) {
      final m = Money.tryParse(ctrl.text);
      if (m != null) {
        await ref.read(storeProductRepoProvider).updateProductDefaultPrice(p.id!, m);
        refreshAllData(ref);
      }
    }
  }

  Future<void> _showAddProductDialog(BuildContext context) async {
    final l10n = AppL10n.of(context);
    final arCtrl = TextEditingController();
    final enCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    Unit unit = Unit.kg;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(l10n.addProduct),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: arCtrl, decoration: InputDecoration(labelText: l10n.nameAr)),
              const SizedBox(height: 8),
              TextField(controller: enCtrl, decoration: InputDecoration(labelText: l10n.nameEn)),
              const SizedBox(height: 8),
              DropdownButtonFormField<Unit>(
                initialValue: unit,
                items: Unit.values.map((u) => DropdownMenuItem(value: u, child: Text(localizedUnit(u, l10n)))).toList(),
                onChanged: (u) => setS(() => unit = u ?? Unit.kg),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: priceCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: l10n.defaultEstPrice),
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
    if (ok == true && arCtrl.text.trim().isNotEmpty) {
      await ref.read(storeProductRepoProvider).saveProduct(
            Product(
              nameAr: arCtrl.text.trim(),
              nameEn: enCtrl.text.trim().isEmpty ? arCtrl.text.trim() : enCtrl.text.trim(),
              unit: unit,
              defaultPrice: Money.tryParse(priceCtrl.text),
              createdAt: DateTime.now().toUtc().toIso8601String(),
            ),
          );
      refreshAllData(ref);
    }
  }
}
