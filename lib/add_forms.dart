import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:tawfeeri/common_widgets.dart';
import 'package:tawfeeri/design_kit.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:tawfeeri/models.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/recipe_categories.dart';
import 'package:tawfeeri/units.dart';
import 'package:tawfeeri/voice_input.dart';
import 'package:tawfeeri/text_utils.dart';
import 'package:tawfeeri/tr.dart';

// ═════════════════════════════════════════════════════════════════════════
// Full-screen "add / edit" sheets. Every "+" button in the app opens one of
// these instead of a small dialog. Forms only collect input and return a
// model; the calling screen persists it.
// ═════════════════════════════════════════════════════════════════════════

Future<T?> showFormSheet<T>(BuildContext context, Widget sheet) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      builder: (_) => sheet,
    );

double? parseNum(String input) {
  const ar = '٠١٢٣٤٥٦٧٨٩';
  final b = StringBuffer();
  for (final ch in input.trim().split('')) {
    final i = ar.indexOf(ch);
    if (i >= 0) {
      b.write(i);
    } else if (ch == '٫' || ch == ',') {
      b.write('.');
    } else if (ch == ' ' || ch == '٬') {
      continue;
    } else {
      b.write(ch);
    }
  }
  return double.tryParse(b.toString());
}

String fmtNum(double v) {
  final r = (v * 100).round() / 100;
  return r == r.roundToDouble() ? r.toInt().toString() : r.toString();
}

String _isoDay(DateTime d) => d.toIso8601String().substring(0, 10);

typedef Choice<T> = ({T value, String label, IconData? icon});

Choice<T> ch<T>(T value, String label, [IconData? icon]) => (value: value, label: label, icon: icon);

// ───────────────────────── frame & field widgets ─────────────────────────

class FormSheetFrame extends StatelessWidget {
  const FormSheetFrame({
    super.key,
    required this.title,
    required this.icon,
    required this.formKey,
    required this.children,
    required this.onSave,
    required this.saveLabel,
  });
  final String title;
  final IconData icon;
  final GlobalKey<FormState> formKey;
  final List<Widget> children;
  final VoidCallback onSave;
  final String saveLabel;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mq = MediaQuery.of(context);
    final inset = mq.viewInsets.bottom;
    final sheetH = (mq.size.height - mq.padding.top - inset) * 0.96;
    final tt = Theme.of(context).textTheme;
    final sem = Theme.of(context).extension<SemanticColors>()!;

    return Padding(
      padding: EdgeInsets.only(bottom: inset),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          height: sheetH,
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
            gradient: isDark
                ? const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF123428), Color(0xFF07140F)])
                : null,
            color: isDark ? null : Theme.of(context).colorScheme.surface,
            border: Border(top: BorderSide(color: Tk.mint.withValues(alpha: 0.5), width: 1.3)),
            boxShadow: [BoxShadow(color: Tk.mint.withValues(alpha: 0.16), blurRadius: 40, spreadRadius: -6)],
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(width: 46, height: 5, decoration: BoxDecoration(color: sem.softBorder, borderRadius: BorderRadius.circular(5))),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
                child: Row(
                  children: [
                    IconOrb(icon: icon, size: 46),
                    const SizedBox(width: 12),
                    Expanded(child: Text(title, style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w800))),
                    BarAction(icon: Icons.close_rounded, onTap: () => Navigator.of(context).pop()),
                  ],
                ),
              ),
              Divider(color: sem.softBorder, height: 1),
              Expanded(
                child: Form(
                  key: formKey,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    children: children,
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.fromLTRB(20, 12, 20, 14 + (inset > 0 ? 0 : mq.padding.bottom)),
                decoration: BoxDecoration(border: Border(top: BorderSide(color: sem.softBorder))),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: onSave,
                    style: FilledButton.styleFrom(
                      backgroundColor: Tk.mint,
                      foregroundColor: const Color(0xFF03211A),
                      minimumSize: const Size(64, 58),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                      textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                    icon: const Icon(LucideIcons.check, size: 22),
                    label: Text(saveLabel),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class GField extends StatelessWidget {
  const GField({
    super.key,
    required this.controller,
    required this.label,
    this.icon,
    this.keyboard,
    this.validator,
    this.maxLines = 1,
    this.readOnly = false,
    this.onTap,
    this.suffix,
    this.hint,
    this.onChanged,
    this.capitalize = TextCapitalization.none,
  });
  final TextEditingController controller;
  final String label;
  final IconData? icon;
  final TextInputType? keyboard;
  final String? Function(String?)? validator;
  final int maxLines;
  final bool readOnly;
  final VoidCallback? onTap;
  final Widget? suffix;
  final String? hint;
  final ValueChanged<String>? onChanged;
  final TextCapitalization capitalize;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboard,
        maxLines: maxLines,
        readOnly: readOnly,
        onTap: onTap,
        validator: validator,
        onChanged: onChanged,
        textCapitalization: capitalize,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: icon == null ? null : Icon(icon, color: Tk.mint, size: 20),
          suffixIcon: suffix,
        ),
      ),
    );
  }
}

class ChoiceWrap<T> extends StatelessWidget {
  const ChoiceWrap({super.key, required this.label, required this.items, required this.value, required this.onChanged});
  final String label;
  final List<Choice<T>> items;
  final T? value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final sem = Theme.of(context).extension<SemanticColors>()!;
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(padding: const EdgeInsets.only(bottom: 8, left: 4, right: 4), child: Text(label, style: tt.labelLarge?.copyWith(color: sem.mutedText, fontWeight: FontWeight.w700))),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: items.map((it) {
              final sel = it.value == value;
              return GestureDetector(
                onTap: () => onChanged(it.value),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    color: sel ? Tk.mint : Tk.mint.withValues(alpha: 0.07),
                    border: Border.all(color: sel ? Tk.mint : sem.softBorder),
                    boxShadow: sel ? [BoxShadow(color: Tk.mint.withValues(alpha: 0.35), blurRadius: 12, spreadRadius: -3)] : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (it.icon != null) ...[Icon(it.icon, size: 17, color: sel ? const Color(0xFF03211A) : Tk.mint), const SizedBox(width: 6)],
                      Text(
                        it.label,
                        style: tt.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: sel ? const Color(0xFF03211A) : Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

/// Numeric field with − / + buttons.
class QtyField extends StatelessWidget {
  const QtyField({
    super.key,
    required this.controller,
    required this.label,
    this.step = 1,
    this.min = 0,
    this.max = 1000000,
    this.validator,
  });
  final TextEditingController controller;
  final String label;
  final double step, min, max;
  final String? Function(String?)? validator;

  void _bump(double d) {
    final cur = parseNum(controller.text) ?? 0;
    final n = (cur + d).clamp(min, max).toDouble();
    controller.text = fmtNum(n);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          _RoundBtn(icon: Icons.remove_rounded, onTap: () => _bump(-step)),
          const SizedBox(width: 10),
          Expanded(
            child: TextFormField(
              controller: controller,
              textAlign: TextAlign.center,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              validator: validator ?? (v) => parseNum(v ?? '') == null ? AppL10n.of(context).invalidNumber : null,
              decoration: InputDecoration(labelText: label),
            ),
          ),
          const SizedBox(width: 10),
          _RoundBtn(icon: Icons.add_rounded, onTap: () => _bump(step), filled: true),
        ],
      ),
    );
  }
}

class _RoundBtn extends StatelessWidget {
  const _RoundBtn({required this.icon, required this.onTap, this.filled = false});
  final IconData icon;
  final VoidCallback onTap;
  final bool filled;
  @override
  Widget build(BuildContext context) => Material(
        color: filled ? Tk.mint : Tk.mint.withValues(alpha: 0.10),
        shape: CircleBorder(side: BorderSide(color: Tk.mint.withValues(alpha: filled ? 0 : 0.4))),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: SizedBox(width: 50, height: 50, child: Icon(icon, color: filled ? const Color(0xFF03211A) : Tk.mint)),
        ),
      );
}

/// Large centered amount input with quick-amount chips.
class AmountField extends StatelessWidget {
  const AmountField({super.key, required this.controller, required this.label, required this.quick});
  final TextEditingController controller;
  final String label;
  final List<int> quick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final ds = DS.of(context);
    final sem = Theme.of(context).extension<SemanticColors>()!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              color: Tk.mint.withValues(alpha: 0.07),
              border: Border.all(color: Tk.mint.withValues(alpha: 0.4)),
            ),
            child: Column(
              children: [
                Text(label, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: sem.mutedText)),
                TextFormField(
                  controller: controller,
                  textAlign: TextAlign.center,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w800, color: Tk.mint),
                  validator: (v) => Money.tryParse(v ?? '') == null ? l10n.invalidNumber : null,
                  decoration: InputDecoration(
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    hintText: '0',
                    suffixText: l10n.egpShort,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsets.only(left: 4, right: 4, bottom: 6),
              child: Text(ds.amountQuick, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: sem.mutedText)),
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: quick.map((q) => GlassPill(label: '$q', onTap: () => controller.text = '$q')).toList(),
          ),
        ],
      ),
    );
  }
}

Future<void> pickDateInto(
  BuildContext context,
  TextEditingController c, {
  required DateTime first,
  required DateTime last,
}) async {
  final cur = DateTime.tryParse(c.text) ?? DateTime.now();
  final picked = await showDatePicker(
    context: context,
    initialDate: cur.isBefore(first) ? first : (cur.isAfter(last) ? last : cur),
    firstDate: first,
    lastDate: last,
  );
  if (picked != null) c.text = _isoDay(picked);
}

List<Choice<Unit>> _unitItems(AppL10n l10n) => Unit.values.map((u) => ch(u, localizedUnit(u, l10n))).toList();

// ═════════════════════════════ Inventory ═════════════════════════════════

class InventoryForm extends ConsumerStatefulWidget {
  const InventoryForm({super.key, this.existing});
  final InventoryItem? existing;

  static Future<InventoryItem?> show(BuildContext context, {InventoryItem? existing}) =>
      showFormSheet<InventoryItem>(context, InventoryForm(existing: existing));

  @override
  ConsumerState<InventoryForm> createState() => _InventoryFormState();
}

class _InventoryFormState extends ConsumerState<InventoryForm> {
  final _key = GlobalKey<FormState>();
  late final TextEditingController _name, _qty, _price, _expiry, _bought, _low, _notes;
  late Unit _unit;
  int? _categoryId;
  int? _productId;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _qty = TextEditingController(text: fmtNum(e?.quantity ?? 1));
    _price = TextEditingController(text: e?.purchasePrice != null ? fmtNum(e!.purchasePrice!.major.toDouble()) : '');
    _expiry = TextEditingController(text: e?.expiryDate ?? '');
    _bought = TextEditingController(text: e?.purchaseDate ?? _isoDay(DateTime.now()));
    _low = TextEditingController(text: fmtNum(e?.lowThreshold ?? 1));
    _notes = TextEditingController(text: e?.notes ?? '');
    _unit = e?.unit ?? Unit.kg;
    _categoryId = e?.categoryId;
    _productId = e?.productId;
  }

  @override
  void dispose() {
    for (final c in [_name, _qty, _price, _expiry, _bought, _low, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  void _quickExpiry(int days) => setState(() => _expiry.text = _isoDay(DateTime.now().add(Duration(days: days))));

  void _save() {
    if (!_key.currentState!.validate()) return;
    final e = widget.existing;
    Navigator.of(context).pop(InventoryItem(
      id: e?.id,
      productId: _productId,
      name: _name.text.trim(),
      categoryId: _categoryId,
      quantity: parseNum(_qty.text) ?? 1,
      unit: _unit,
      purchasePrice: Money.tryParse(_price.text),
      purchaseDate: _bought.text.trim().isEmpty ? _isoDay(DateTime.now()) : _bought.text.trim(),
      expiryDate: _expiry.text.trim().isEmpty ? null : _expiry.text.trim(),
      lowThreshold: parseNum(_low.text) ?? 1.0,
      imagePath: e?.imagePath,
      notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
    ));
  }

  void _fromVoice(String phrase) {
    final item = parseVoiceItem(phrase);
    if (item.name.isEmpty) return;
    setState(() {
      _name.text = item.name;
      if (item.quantity != null) _qty.text = fmtNum(item.quantity!);
      if (item.unit != null) _unit = item.unit!;
      if (item.price != null) _price.text = fmtNum(item.price!);
    });
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text('${tr(context, 'تمت الإضافة', 'Added')}: ${item.name}')));
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final ds = DS.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final cats = (ref.watch(categoriesProvider).valueOrNull ?? []).where((c) => c.kind == 'product').toList();
    final prods = ref.watch(productsProvider).valueOrNull ?? [];

    return FormSheetFrame(
      title: widget.existing == null ? l10n.addInventoryItem : l10n.editInventoryItem,
      icon: LucideIcons.package,
      formKey: _key,
      onSave: _save,
      saveLabel: l10n.save,
      children: [
        if (widget.existing == null) ...[
          VoiceMicButton(onResult: _fromVoice),
          const SizedBox(height: 12),
        ],
        if (widget.existing == null && prods.isNotEmpty) ...[
          GlassSection(ds.quickPick),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: prods.length.clamp(0, 24),
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final p = prods[i];
                return GlassPill(
                  label: p.localizedName(lang),
                  onTap: () => setState(() {
                    _name.text = p.localizedName(lang);
                    _unit = p.unit;
                    _categoryId = p.categoryId;
                    _productId = p.id;
                    if (p.defaultPrice != null) _price.text = fmtNum(p.defaultPrice!.major.toDouble());
                  }),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
        ],
        GlassSection(ds.basics),
        GField(
          controller: _name,
          label: l10n.productName,
          icon: LucideIcons.tag,
          capitalize: TextCapitalization.words,
          validator: (v) => (v == null || v.trim().isEmpty) ? l10n.requiredField : null,
        ),
        if (cats.isNotEmpty)
          ChoiceWrap<int?>(
            label: l10n.category,
            value: _categoryId,
            items: cats.map((c) => ch<int?>(c.id, c.localizedName(lang))).toList(),
            onChanged: (v) => setState(() => _categoryId = v),
          ),
        QtyField(controller: _qty, label: l10n.quantity, step: 1, validator: (v) => (parseNum(v ?? '') ?? -1) < 0 ? l10n.invalidNumber : null),
        ChoiceWrap<Unit>(label: l10n.unit, value: _unit, items: _unitItems(l10n), onChanged: (u) => setState(() => _unit = u)),
        GlassSection(ds.pricing),
        GField(
          controller: _price,
          label: '${l10n.purchasePrice} (${l10n.optional})',
          icon: LucideIcons.coins,
          keyboard: const TextInputType.numberWithOptions(decimal: true),
        ),
        GlassSection(ds.dates),
        GField(
          controller: _bought,
          label: l10n.purchaseDate,
          icon: LucideIcons.calendar,
          readOnly: true,
          onTap: () => pickDateInto(context, _bought, first: DateTime(2020), last: DateTime.now().add(const Duration(days: 1))),
        ),
        GField(
          controller: _expiry,
          label: '${l10n.expiryDate} (${l10n.optional})',
          icon: LucideIcons.clock,
          readOnly: true,
          onTap: () async {
            await pickDateInto(context, _expiry, first: DateTime.now().subtract(const Duration(days: 60)), last: DateTime.now().add(const Duration(days: 3650)));
            if (mounted) setState(() {});
          },
          suffix: _expiry.text.isEmpty ? null : IconButton(icon: const Icon(Icons.close_rounded, size: 18), onPressed: () => setState(() => _expiry.clear())),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            GlassPill(label: ds.in3d, onTap: () => _quickExpiry(3)),
            GlassPill(label: ds.in1w, onTap: () => _quickExpiry(7)),
            GlassPill(label: ds.in1m, onTap: () => _quickExpiry(30)),
            GlassPill(label: ds.in6m, onTap: () => _quickExpiry(180)),
          ],
        ),
        const SizedBox(height: 18),
        GlassSection(ds.stockAlert),
        QtyField(controller: _low, label: ds.lowAtHint, step: 0.5),
        GlassSection(ds.moreDetails),
        GField(controller: _notes, label: '${l10n.notes} (${l10n.optional})', icon: LucideIcons.fileText, maxLines: 3),
      ],
    );
  }
}

// ═════════════════════════════ Expense ═══════════════════════════════════

class ExpenseForm extends ConsumerStatefulWidget {
  const ExpenseForm({super.key, this.existing});
  final Expense? existing;

  static Future<Expense?> show(BuildContext context, {Expense? existing}) =>
      showFormSheet<Expense>(context, ExpenseForm(existing: existing));

  @override
  ConsumerState<ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends ConsumerState<ExpenseForm> {
  final _key = GlobalKey<FormState>();
  late final TextEditingController _amount, _note, _date;
  String? _cat;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _amount = TextEditingController(text: e != null ? fmtNum(e.amount.major.toDouble()) : '');
    _note = TextEditingController(text: e?.note ?? '');
    _date = TextEditingController(text: e != null ? e.spentAt.substring(0, 10) : _isoDay(DateTime.now()));
    _cat = e?.categoryCode ?? 'groceries';
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    _date.dispose();
    super.dispose();
  }

  void _save() {
    if (!_key.currentState!.validate()) return;
    final m = Money.tryParse(_amount.text)!;
    if (m.minor <= 0) return;
    final picked = DateTime.tryParse(_date.text) ?? DateTime.now();
    final now = DateTime.now();
    final when = DateTime(picked.year, picked.month, picked.day, now.hour, now.minute);
    final e = widget.existing;
    final keepOriginal = e != null && e.spentAt.substring(0, 10) == _date.text;
    Navigator.of(context).pop(Expense(
      id: e?.id,
      amount: m,
      categoryCode: _cat,
      spentAt: keepOriginal ? e.spentAt : when.toUtc().toIso8601String(),
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
      purchaseId: e?.purchaseId,
    ));
  }

  void _fromVoice(String phrase) {
    final item = parseVoiceItem(phrase);
    final amount = item.price ?? item.quantity;
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
        content: Text(tr(context, 'لم أفهم المبلغ، قل مثلا: صرفت 150 على خضار', 'I missed the amount, try: spent 150 on vegetables')),
      ));
      return;
    }
    setState(() {
      _amount.text = fmtNum(amount);
      if (item.name.isNotEmpty) _note.text = item.name;
    });
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text('${tr(context, 'تم تسجيل المصروف', 'Expense added')}: ${fmtNum(amount)}')));
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final ds = DS.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final cats = (ref.watch(categoriesProvider).valueOrNull ?? []).where((c) => c.kind == 'expense').toList();

    return FormSheetFrame(
      title: widget.existing == null ? ds.newExpense : ds.editExpenseT,
      icon: LucideIcons.receipt,
      formKey: _key,
      onSave: _save,
      saveLabel: l10n.save,
      children: [
        if (widget.existing == null) ...[
          VoiceMicButton(onResult: _fromVoice),
          const SizedBox(height: 12),
        ],
        AmountField(controller: _amount, label: l10n.expenseAmount, quick: const [20, 50, 100, 200, 500, 1000]),
        if (cats.isNotEmpty)
          ChoiceWrap<String?>(
            label: l10n.expenseCategory,
            value: _cat,
            items: cats.map((c) => ch<String?>(c.code, c.localizedName(lang))).toList(),
            onChanged: (v) => setState(() => _cat = v),
          ),
        GField(
          controller: _date,
          label: l10n.expenseDate,
          icon: LucideIcons.calendar,
          readOnly: true,
          onTap: () => pickDateInto(context, _date, first: DateTime(2020), last: DateTime.now()),
        ),
        GField(controller: _note, label: '${l10n.expenseNote} (${l10n.optional})', icon: LucideIcons.fileText, maxLines: 2),
      ],
    );
  }
}

// ═════════════════════════════ Budget ════════════════════════════════════

class BudgetForm extends StatefulWidget {
  const BudgetForm({super.key, this.current});
  final Budget? current;

  static Future<Budget?> show(BuildContext context, {Budget? current}) =>
      showFormSheet<Budget>(context, BudgetForm(current: current));

  @override
  State<BudgetForm> createState() => _BudgetFormState();
}

class _BudgetFormState extends State<BudgetForm> {
  final _key = GlobalKey<FormState>();
  late final TextEditingController _amount;
  late String _period;

  @override
  void initState() {
    super.initState();
    _amount = TextEditingController(text: widget.current != null ? fmtNum(widget.current!.amount.major.toDouble()) : '');
    _period = widget.current?.period ?? 'monthly';
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  List<int> get _quick => switch (_period) {
        'daily' => const [50, 100, 150, 200, 300],
        'weekly' => const [500, 1000, 1500, 2000, 3000],
        _ => const [2000, 3000, 5000, 8000, 10000],
      };

  void _save() {
    if (!_key.currentState!.validate()) return;
    Navigator.of(context).pop(Budget(
      period: _period,
      amount: Money.tryParse(_amount.text)!,
      startDate: _isoDay(DateTime.now()),
      isActive: true,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final ds = DS.of(context);
    return FormSheetFrame(
      title: l10n.setBudgetNow,
      icon: LucideIcons.wallet,
      formKey: _key,
      onSave: _save,
      saveLabel: l10n.save,
      children: [
        GlassSection(ds.budgetPeriod),
        GlassSegments<String>(
          value: _period,
          onChanged: (v) => setState(() => _period = v),
          items: [
            (value: 'daily', label: l10n.periodDaily),
            (value: 'weekly', label: l10n.periodWeekly),
            (value: 'monthly', label: l10n.periodMonthly),
          ],
        ),
        const SizedBox(height: 20),
        AmountField(controller: _amount, label: l10n.budgetAmount, quick: _quick),
      ],
    );
  }
}

// ═════════════════════════════ Shopping item ═════════════════════════════

typedef ShoppingDraft = ({String name, double quantity, Unit unit, Money price});

class ShoppingItemForm extends ConsumerStatefulWidget {
  const ShoppingItemForm({super.key});
  static Future<ShoppingDraft?> show(BuildContext context) =>
      showFormSheet<ShoppingDraft>(context, const ShoppingItemForm());

  @override
  ConsumerState<ShoppingItemForm> createState() => _ShoppingItemFormState();
}

class _ShoppingItemFormState extends ConsumerState<ShoppingItemForm> {
  final _key = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _qty = TextEditingController(text: '1');
  final _price = TextEditingController();
  Unit _unit = Unit.piece;

  @override
  void dispose() {
    _name.dispose();
    _qty.dispose();
    _price.dispose();
    super.dispose();
  }

  void _fromVoice(String phrase) {
    final item = parseVoiceItem(phrase);
    if (item.name.isEmpty) return;
    setState(() {
      _name.text = item.name;
      if (item.quantity != null) _qty.text = fmtNum(item.quantity!);
      if (item.unit != null) _unit = item.unit!;
      if (item.price != null) _price.text = fmtNum(item.price!);
    });
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text('${tr(context, 'تمت الإضافة', 'Added')}: ${item.name}')));
    _save();
  }

  void _save() {
    if (!_key.currentState!.validate()) return;
    Navigator.of(context).pop((
      name: _name.text.trim(),
      quantity: parseNum(_qty.text) ?? 1.0,
      unit: _unit,
      price: Money.tryParse(_price.text) ?? Money.zero,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final ds = DS.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final prods = ref.watch(productsProvider).valueOrNull ?? [];
    return FormSheetFrame(
      title: l10n.addManualItem,
      icon: LucideIcons.shoppingBag,
      formKey: _key,
      onSave: _save,
      saveLabel: l10n.save,
      children: [
        VoiceMicButton(onResult: _fromVoice),
        const SizedBox(height: 12),
        if (prods.isNotEmpty) ...[
          GlassSection(ds.quickPick),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: prods.length.clamp(0, 24),
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final p = prods[i];
                return GlassPill(
                  label: p.localizedName(lang),
                  onTap: () => setState(() {
                    _name.text = p.localizedName(lang);
                    _unit = p.unit;
                    if (p.defaultPrice != null) _price.text = fmtNum(p.defaultPrice!.major.toDouble());
                  }),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
        ],
        GlassSection(ds.basics),
        GField(
          controller: _name,
          label: l10n.productName,
          icon: LucideIcons.tag,
          capitalize: TextCapitalization.words,
          validator: (v) => (v == null || v.trim().isEmpty) ? l10n.requiredField : null,
        ),
        QtyField(controller: _qty, label: l10n.quantity, step: 1, min: 0.25),
        ChoiceWrap<Unit>(label: l10n.unit, value: _unit, items: _unitItems(l10n), onChanged: (u) => setState(() => _unit = u)),
        GlassSection(ds.pricing),
        GField(
          controller: _price,
          label: '${l10n.estCost} (${l10n.optional})',
          icon: LucideIcons.coins,
          keyboard: const TextInputType.numberWithOptions(decimal: true),
        ),
      ],
    );
  }
}

// ═════════════════════════════ Meal ══════════════════════════════════════

typedef MealDraft = ({String title, int? recipeId, Money cost, String day, String mealType, int servings});

class MealForm extends ConsumerStatefulWidget {
  const MealForm({super.key, this.defaultServings = 4});
  final int defaultServings;
  static Future<MealDraft?> show(BuildContext context, {int defaultServings = 4}) =>
      showFormSheet<MealDraft>(context, MealForm(defaultServings: defaultServings));

  @override
  ConsumerState<MealForm> createState() => _MealFormState();
}

class _MealFormState extends ConsumerState<MealForm> {
  final _key = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _day = TextEditingController(text: _isoDay(DateTime.now()));
  late final TextEditingController _servings = TextEditingController(text: '${widget.defaultServings}');
  String _type = 'lunch';
  Recipe? _picked;

  @override
  void dispose() {
    _title.dispose();
    _day.dispose();
    _servings.dispose();
    super.dispose();
  }

  void _save() {
    if (!_key.currentState!.validate()) return;
    final lang = Localizations.localeOf(context).languageCode;
    final r = _picked;
    final keep = r != null && r.localizedName(lang) == _title.text.trim();
    Navigator.of(context).pop((
      title: _title.text.trim(),
      recipeId: keep ? r.id : null,
      cost: keep ? r.estimatedCost : Money.zero,
      day: _day.text,
      mealType: _type,
      servings: (parseNum(_servings.text) ?? widget.defaultServings.toDouble()).round().clamp(1, 50),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final ds = DS.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final recipes = ref.watch(recipesProvider).valueOrNull ?? [];
    return FormSheetFrame(
      title: l10n.addMealManual,
      icon: LucideIcons.utensils,
      formKey: _key,
      onSave: _save,
      saveLabel: l10n.save,
      children: [
        if (recipes.isNotEmpty) ...[
          GlassSection(ds.fromRecipes),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: recipes.length.clamp(0, 30),
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final r = recipes[i];
                return GlassPill(
                  label: r.localizedName(lang),
                  onTap: () => setState(() {
                    _picked = r;
                    _title.text = r.localizedName(lang);
                    _servings.text = '${r.servings}';
                  }),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
        ],
        GlassSection(ds.basics),
        GField(
          controller: _title,
          label: ds.dishName,
          icon: LucideIcons.utensils,
          capitalize: TextCapitalization.words,
          validator: (v) => (v == null || v.trim().isEmpty) ? l10n.requiredField : null,
        ),
        ChoiceWrap<String>(
          label: ds.mealType,
          value: _type,
          onChanged: (v) => setState(() => _type = v),
          items: [
            ch('breakfast', l10n.mealBreakfast, Icons.free_breakfast_outlined),
            ch('lunch', l10n.mealLunch, Icons.lunch_dining_outlined),
            ch('dinner', l10n.mealDinner, Icons.dinner_dining_outlined),
            ch('snack', l10n.mealSnack, Icons.cookie_outlined),
          ],
        ),
        GField(
          controller: _day,
          label: ds.mealDay,
          icon: LucideIcons.calendar,
          readOnly: true,
          onTap: () => pickDateInto(context, _day, first: DateTime.now().subtract(const Duration(days: 1)), last: DateTime.now().add(const Duration(days: 90))),
        ),
        QtyField(controller: _servings, label: ds.servingsLabel, step: 1, min: 1, max: 50),
      ],
    );
  }
}

// ═════════════════════════════ Household member ══════════════════════════

class MemberForm extends StatefulWidget {
  const MemberForm({super.key, this.existing});
  final HouseholdMember? existing;
  static Future<HouseholdMember?> show(BuildContext context, {HouseholdMember? existing}) =>
      showFormSheet<HouseholdMember>(context, MemberForm(existing: existing));

  @override
  State<MemberForm> createState() => _MemberFormState();
}

class _MemberFormState extends State<MemberForm> {
  final _key = GlobalKey<FormState>();
  late final TextEditingController _name, _factor, _allergy;
  late String _age;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _factor = TextEditingController(text: fmtNum(e?.portionFactor ?? 1.0));
    _allergy = TextEditingController(text: e?.allergies ?? '');
    _age = e?.ageGroup ?? 'adult';
  }

  @override
  void dispose() {
    _name.dispose();
    _factor.dispose();
    _allergy.dispose();
    super.dispose();
  }

  void _setAge(String v) {
    setState(() {
      _age = v;
      _factor.text = switch (v) {
        'child' => '0.5',
        'teen' => '0.85',
        'senior' => '0.8',
        _ => '1',
      };
    });
  }

  void _save() {
    if (!_key.currentState!.validate()) return;
    final e = widget.existing;
    Navigator.of(context).pop(HouseholdMember(
      id: e?.id,
      name: _name.text.trim(),
      ageGroup: _age,
      portionFactor: parseNum(_factor.text) ?? 1.0,
      allergies: _allergy.text.trim().isEmpty ? null : _allergy.text.trim(),
      createdAt: e?.createdAt ?? DateTime.now().toUtc().toIso8601String(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final ds = DS.of(context);
    return FormSheetFrame(
      title: widget.existing == null ? l10n.addMember : l10n.editMember,
      icon: LucideIcons.userPlus,
      formKey: _key,
      onSave: _save,
      saveLabel: l10n.save,
      children: [
        GlassSection(ds.basics),
        GField(
          controller: _name,
          label: l10n.memberName,
          icon: LucideIcons.user,
          capitalize: TextCapitalization.words,
          validator: (v) => (v == null || v.trim().isEmpty) ? l10n.requiredField : null,
        ),
        ChoiceWrap<String>(
          label: l10n.ageGroup,
          value: _age,
          onChanged: _setAge,
          items: [
            ch('child', l10n.ageChild),
            ch('teen', l10n.ageTeen),
            ch('adult', l10n.ageAdult),
            ch('senior', l10n.ageSenior),
          ],
        ),
        QtyField(controller: _factor, label: l10n.portionFactor, step: 0.25, min: 0.25, max: 3),
        GField(controller: _allergy, label: '${l10n.allergies} (${l10n.optional})', icon: LucideIcons.alertTriangle, maxLines: 2),
      ],
    );
  }
}

// ═════════════════════════════ Store ═════════════════════════════════════

class StoreForm extends StatefulWidget {
  const StoreForm({super.key, this.existing});
  final Store? existing;
  static Future<Store?> show(BuildContext context, {Store? existing}) =>
      showFormSheet<Store>(context, StoreForm(existing: existing));

  @override
  State<StoreForm> createState() => _StoreFormState();
}

class _StoreFormState extends State<StoreForm> {
  final _key = GlobalKey<FormState>();
  late final TextEditingController _name, _area, _address, _phone, _hours, _fee, _notes;
  late String _type;
  late bool _delivers;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _area = TextEditingController(text: e?.area ?? '');
    _address = TextEditingController(text: e?.address ?? '');
    _phone = TextEditingController(text: e?.phone ?? '');
    _hours = TextEditingController(text: e?.openingHours ?? '');
    _fee = TextEditingController(text: e?.deliveryFee != null ? fmtNum(e!.deliveryFee!.major.toDouble()) : '');
    _notes = TextEditingController(text: e?.notes ?? '');
    _type = e?.type ?? 'supermarket';
    _delivers = e?.delivers ?? false;
  }

  @override
  void dispose() {
    for (final c in [_name, _area, _address, _phone, _hours, _fee, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _n(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  void _save() {
    if (!_key.currentState!.validate()) return;
    final e = widget.existing;
    Navigator.of(context).pop(Store(
      id: e?.id,
      name: _name.text.trim(),
      type: _type,
      address: _n(_address),
      area: _n(_area),
      phone: _n(_phone),
      notes: _n(_notes),
      imagePath: e?.imagePath,
      delivers: _delivers,
      deliveryFee: _delivers ? Money.tryParse(_fee.text) : null,
      openingHours: _n(_hours),
      isFavorite: e?.isFavorite ?? false,
      createdAt: e?.createdAt ?? DateTime.now().toUtc().toIso8601String(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final ds = DS.of(context);
    final sem = Theme.of(context).extension<SemanticColors>()!;
    return FormSheetFrame(
      title: widget.existing == null ? l10n.addStore : l10n.editStore,
      icon: LucideIcons.store,
      formKey: _key,
      onSave: _save,
      saveLabel: l10n.save,
      children: [
        GlassSection(ds.basics),
        GField(
          controller: _name,
          label: l10n.storeName,
          icon: LucideIcons.store,
          capitalize: TextCapitalization.words,
          validator: (v) => (v == null || v.trim().isEmpty) ? l10n.requiredField : null,
        ),
        ChoiceWrap<String>(
          label: l10n.storeType,
          value: _type,
          onChanged: (v) => setState(() => _type = v),
          items: [
            ch('supermarket', l10n.storeSupermarket),
            ch('grocery', l10n.storeGrocery),
            ch('produce', l10n.storeProduce),
            ch('butcher', l10n.storeButcher),
            ch('poultry', l10n.storePoultry),
            ch('fish', l10n.storeFish),
            ch('bakery', l10n.storeBakery),
          ],
        ),
        GField(controller: _area, label: '${l10n.storeArea} (${l10n.optional})', icon: LucideIcons.globe),
        GField(controller: _address, label: '${l10n.storeAddress} (${l10n.optional})', icon: LucideIcons.home, maxLines: 2),
        GlassSection(ds.contactDelivery),
        GField(controller: _phone, label: '${l10n.storePhone} (${l10n.optional})', icon: LucideIcons.bell, keyboard: TextInputType.phone),
        GField(controller: _hours, label: '${l10n.openingHours} (${l10n.optional})', icon: LucideIcons.clock),
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: Tk.mint.withValues(alpha: 0.06),
            border: Border.all(color: sem.softBorder),
          ),
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.delivers, style: const TextStyle(fontWeight: FontWeight.w700)),
            value: _delivers,
            onChanged: (v) => setState(() => _delivers = v),
          ),
        ),
        if (_delivers)
          GField(
            controller: _fee,
            label: l10n.deliveryFee,
            icon: LucideIcons.coins,
            keyboard: const TextInputType.numberWithOptions(decimal: true),
          ),
        GField(controller: _notes, label: '${l10n.notes} (${l10n.optional})', icon: LucideIcons.fileText, maxLines: 2),
      ],
    );
  }
}

// ═════════════════════════════ Product ═══════════════════════════════════

/// Result of [ProductForm]: either a saved [product] or a request to delete.
class ProductFormResult {
  const ProductFormResult.saved(Product this.product) : deleted = false;
  const ProductFormResult.deleted() : product = null, deleted = true;
  final Product? product;
  final bool deleted;
}

class ProductForm extends ConsumerStatefulWidget {
  const ProductForm({super.key, this.existing, this.initialCategoryId});
  final Product? existing;
  final int? initialCategoryId;

  static Future<ProductFormResult?> show(BuildContext context, {Product? existing, int? initialCategoryId}) =>
      showFormSheet<ProductFormResult>(context, ProductForm(existing: existing, initialCategoryId: initialCategoryId));

  @override
  ConsumerState<ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends ConsumerState<ProductForm> {
  final _key = GlobalKey<FormState>();
  late final TextEditingController _ar = TextEditingController(text: widget.existing?.nameAr ?? '');
  late final TextEditingController _en = TextEditingController(text: widget.existing?.nameEn ?? '');
  late final TextEditingController _price = TextEditingController(
      text: widget.existing?.defaultPrice != null ? fmtNum(widget.existing!.defaultPrice!.major.toDouble()) : '');
  late Unit _unit = widget.existing?.unit ?? Unit.kg;
  late int? _cat = widget.existing?.categoryId ?? widget.initialCategoryId;

  @override
  void dispose() {
    _ar.dispose();
    _en.dispose();
    _price.dispose();
    super.dispose();
  }

  String _norm(String v) => normalizeText(v);

  bool _nameTaken(String name) {
    final n = _norm(name);
    if (n.isEmpty) return false;
    final all = ref.read(productsProvider).valueOrNull ?? const <Product>[];
    for (final p in all) {
      if (p.id != null && p.id == widget.existing?.id) continue;
      if (_norm(p.nameAr) == n || _norm(p.nameEn) == n) return true;
    }
    return false;
  }

  void _save() {
    if (!_key.currentState!.validate()) return;
    final ar = _ar.text.trim();
    final en = _en.text.trim();
    final old = widget.existing;
    Navigator.of(context).pop(ProductFormResult.saved(Product(
      id: old?.id,
      nameAr: ar.isEmpty ? en : ar,
      nameEn: en.isEmpty ? ar : en,
      categoryId: _cat,
      unit: _unit,
      defaultPrice: Money.tryParse(_price.text),
      isSeed: old?.isSeed ?? false,
      createdAt: old?.createdAt ?? DateTime.now().toUtc().toIso8601String(),
    )));
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr(ctx, 'حذف المنتج؟', 'Delete product?')),
        content: Text(tr(ctx, 'هيتم حذف "${widget.existing!.nameAr}" نهائيا.', 'This will permanently delete "${widget.existing!.nameEn}".')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr(ctx, 'إلغاء', 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr(ctx, 'حذف', 'Delete'))),
        ],
      ),
    );
    if (ok == true && mounted) Navigator.of(context).pop(const ProductFormResult.deleted());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final ds = DS.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final cats = (ref.watch(categoriesProvider).valueOrNull ?? []).where((c) => c.kind == 'product').toList();
    final existing = widget.existing;
    final taken = tr(context, 'المنتج ده موجود بالفعل', 'This product already exists');
    return FormSheetFrame(
      title: existing == null ? l10n.addProduct : tr(context, 'تعديل المنتج', 'Edit product'),
      icon: LucideIcons.tag,
      formKey: _key,
      onSave: _save,
      saveLabel: l10n.save,
      children: [
        GlassSection(ds.basics),
        GField(
          controller: _ar,
          label: l10n.nameAr,
          icon: LucideIcons.tag,
          validator: (v) {
            if ((v ?? '').trim().isEmpty && _en.text.trim().isEmpty) return l10n.requiredField;
            if (_nameTaken(v ?? '')) return taken;
            return null;
          },
        ),
        GField(
          controller: _en,
          label: l10n.nameEn,
          icon: LucideIcons.globe,
          validator: (v) => _nameTaken(v ?? '') ? taken : null,
        ),
        if (cats.isNotEmpty)
          ChoiceWrap<int?>(
            label: l10n.category,
            value: _cat,
            items: cats.map((c) => ch<int?>(c.id, c.localizedName(lang))).toList(),
            onChanged: (v) => setState(() => _cat = v),
          ),
        ChoiceWrap<Unit>(label: l10n.unit, value: _unit, items: _unitItems(l10n), onChanged: (u) => setState(() => _unit = u)),
        GlassSection(ds.pricing),
        GField(
          controller: _price,
          label: l10n.defaultEstPrice,
          icon: LucideIcons.coins,
          keyboard: const TextInputType.numberWithOptions(decimal: true),
          validator: (v) {
            final t = (v ?? '').trim();
            if (t.isNotEmpty && Money.tryParse(t) == null) return l10n.invalidNumber;
            return null;
          },
        ),
        if (existing != null && !existing.isSeed) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _delete,
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
              minimumSize: const Size(64, 52),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
            icon: const Icon(LucideIcons.trash2, size: 20),
            label: Text(tr(context, 'حذف المنتج', 'Delete product')),
          ),
        ],
      ],
    );
  }
}

class PriceForm extends StatefulWidget {
  const PriceForm({super.key, required this.name, this.current});
  final String name;
  final Money? current;
  static Future<Money?> show(BuildContext context, {required String name, Money? current}) =>
      showFormSheet<Money>(context, PriceForm(name: name, current: current));

  @override
  State<PriceForm> createState() => _PriceFormState();
}

class _PriceFormState extends State<PriceForm> {
  final _key = GlobalKey<FormState>();
  late final TextEditingController _price =
      TextEditingController(text: widget.current != null ? fmtNum(widget.current!.major.toDouble()) : '');

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final ds = DS.of(context);
    return FormSheetFrame(
      title: '${ds.priceTitle}: ${widget.name}',
      icon: LucideIcons.coins,
      formKey: _key,
      onSave: () {
        if (_key.currentState!.validate()) Navigator.of(context).pop(Money.tryParse(_price.text));
      },
      saveLabel: l10n.save,
      children: [
        AmountField(controller: _price, label: l10n.defaultEstPrice, quick: const [5, 10, 25, 50, 100, 250]),
      ],
    );
  }
}

// ═════════════════════════════ Recipe ════════════════════════════════════

class RecipeDraft {
  RecipeDraft({
    required this.nameAr,
    required this.nameEn,
    required this.description,
    required this.category,
    required this.cuisine,
    required this.prepMinutes,
    required this.cookMinutes,
    required this.difficulty,
    required this.servings,
    required this.ingredients,
    required this.steps,
  });
  final String nameAr, nameEn, description, category, cuisine, difficulty;
  final int prepMinutes, cookMinutes, servings;
  final List<({String name, double quantity, Unit unit})> ingredients;
  final List<String> steps;
}

class _IngRow {
  _IngRow() : name = TextEditingController(), qty = TextEditingController(text: '1');
  final TextEditingController name, qty;
  Unit unit = Unit.piece;
  void dispose() {
    name.dispose();
    qty.dispose();
  }
}

class RecipeForm extends StatefulWidget {
  const RecipeForm({super.key});
  static Future<RecipeDraft?> show(BuildContext context) => showFormSheet<RecipeDraft>(context, const RecipeForm());

  @override
  State<RecipeForm> createState() => _RecipeFormState();
}

class _RecipeFormState extends State<RecipeForm> {
  final _key = GlobalKey<FormState>();
  final _ar = TextEditingController();
  final _en = TextEditingController();
  final _desc = TextEditingController();
  final _prep = TextEditingController(text: '15');
  final _cook = TextEditingController(text: '25');
  final _serv = TextEditingController(text: '4');
  final List<_IngRow> _ings = [_IngRow()];
  final List<TextEditingController> _steps = [TextEditingController()];
  String _cuisine = 'egyptian_arab';
  String _category = 'lunch';
  String _difficulty = 'easy';

  @override
  void dispose() {
    for (final c in [_ar, _en, _desc, _prep, _cook, _serv]) {
      c.dispose();
    }
    for (final r in _ings) {
      r.dispose();
    }
    for (final s in _steps) {
      s.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!_key.currentState!.validate()) return;
    final ar = _ar.text.trim();
    final en = _en.text.trim();
    final ings = _ings
        .where((r) => r.name.text.trim().isNotEmpty)
        .map((r) => (name: r.name.text.trim(), quantity: parseNum(r.qty.text) ?? 1.0, unit: r.unit))
        .toList();
    final steps = _steps.map((s) => s.text.trim()).where((s) => s.isNotEmpty).toList();
    Navigator.of(context).pop(RecipeDraft(
      nameAr: ar.isEmpty ? en : ar,
      nameEn: en.isEmpty ? ar : en,
      description: _desc.text.trim(),
      category: _category,
      cuisine: _cuisine,
      prepMinutes: (parseNum(_prep.text) ?? 15).round(),
      cookMinutes: (parseNum(_cook.text) ?? 25).round(),
      difficulty: _difficulty,
      servings: (parseNum(_serv.text) ?? 4).round().clamp(1, 50),
      ingredients: ings,
      steps: steps,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final ds = DS.of(context);
    final sem = Theme.of(context).extension<SemanticColors>()!;

    return FormSheetFrame(
      title: l10n.addRecipe,
      icon: LucideIcons.bookOpen,
      formKey: _key,
      onSave: _save,
      saveLabel: l10n.save,
      children: [
        GlassSection(ds.basics),
        GField(
          controller: _ar,
          label: l10n.nameAr,
          icon: LucideIcons.chefHat,
          validator: (v) => ((v ?? '').trim().isEmpty && _en.text.trim().isEmpty) ? l10n.requiredField : null,
        ),
        GField(controller: _en, label: l10n.nameEn, icon: LucideIcons.globe),
        GField(controller: _desc, label: '${ds.description} (${l10n.optional})', icon: LucideIcons.fileText, maxLines: 2),
        ChoiceWrap<String>(
          label: ds.cuisine,
          value: _cuisine,
          onChanged: (v) => setState(() => _cuisine = v),
          items: [
            ch('egyptian_arab', l10n.cuisineEgyptian),
            ch('western_world', l10n.cuisineWestern),
          ],
        ),
        ChoiceWrap<String>(
          label: ds.mealType,
          value: _category,
          onChanged: (v) => setState(() => _category = v),
          items: kRecipeCategories.map((c) => ch(c.code, c.label(Localizations.localeOf(context).languageCode))).toList(),
        ),
        ChoiceWrap<String>(
          label: ds.difficulty,
          value: _difficulty,
          onChanged: (v) => setState(() => _difficulty = v),
          items: [
            ch('easy', l10n.difficultyEasy),
            ch('medium', l10n.difficultyMedium),
            ch('hard', l10n.difficultyHard),
          ],
        ),
        QtyField(controller: _prep, label: ds.prepMin, step: 5, min: 0, max: 600),
        QtyField(controller: _cook, label: ds.cookMin, step: 5, min: 0, max: 600),
        QtyField(controller: _serv, label: ds.servingsLabel, step: 1, min: 1, max: 50),
        GlassSection(l10n.ingredients),
        ..._ings.asMap().entries.map((en) {
          final i = en.key;
          final r = en.value;
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              color: Tk.mint.withValues(alpha: 0.05),
              border: Border.all(color: sem.softBorder),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: r.name,
                        decoration: InputDecoration(labelText: '${ds.ingredientName} ${i + 1}'),
                        validator: (v) => (i == 0 && (v ?? '').trim().isEmpty) ? l10n.requiredField : null,
                      ),
                    ),
                    if (_ings.length > 1)
                      MiniAction(
                        icon: LucideIcons.trash2,
                        color: sem.danger,
                        onTap: () => setState(() => _ings.removeAt(i).dispose()),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    SizedBox(
                      width: 110,
                      child: TextFormField(
                        controller: r.qty,
                        textAlign: TextAlign.center,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(labelText: l10n.quantity),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: Unit.values.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 6),
                          itemBuilder: (_, k) {
                            final u = Unit.values[k];
                            final sel = r.unit == u;
                            return GestureDetector(
                              onTap: () => setState(() => r.unit = u),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                alignment: Alignment.center,
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  color: sel ? Tk.mint : Tk.mint.withValues(alpha: 0.07),
                                  border: Border.all(color: sel ? Tk.mint : sem.softBorder),
                                ),
                                child: Text(
                                  localizedUnit(u, l10n),
                                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: sel ? const Color(0xFF03211A) : null),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: GlassPill(label: ds.addIngredient, icon: Icons.add_rounded, onTap: () => setState(() => _ings.add(_IngRow()))),
        ),
        const SizedBox(height: 20),
        GlassSection(l10n.steps),
        ..._steps.asMap().entries.map((en) {
          final i = en.key;
          final c = en.value;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  margin: const EdgeInsets.only(top: 10, left: 2, right: 2),
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: Tk.mint),
                  child: Text('${i + 1}', style: const TextStyle(color: Color(0xFF03211A), fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: c,
                    maxLines: 2,
                    decoration: InputDecoration(labelText: '${ds.stepText} ${i + 1}'),
                    validator: (v) => (i == 0 && (v ?? '').trim().isEmpty) ? l10n.requiredField : null,
                  ),
                ),
                if (_steps.length > 1)
                  MiniAction(
                    icon: LucideIcons.trash2,
                    color: sem.danger,
                    onTap: () => setState(() => _steps.removeAt(i).dispose()),
                  ),
              ],
            ),
          );
        }),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: GlassPill(label: ds.addStep, icon: Icons.add_rounded, onTap: () => setState(() => _steps.add(TextEditingController()))),
        ),
      ],
    );
  }
}

// ═════════════════════════════ Name ══════════════════════════════════════

class NameForm extends StatefulWidget {
  const NameForm({super.key, required this.current});
  final String current;
  static Future<String?> show(BuildContext context, String current) =>
      showFormSheet<String>(context, NameForm(current: current));

  @override
  State<NameForm> createState() => _NameFormState();
}

class _NameFormState extends State<NameForm> {
  final _key = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(text: widget.current);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final ds = DS.of(context);
    return FormSheetFrame(
      title: ds.editName,
      icon: LucideIcons.user,
      formKey: _key,
      onSave: () {
        if (_key.currentState!.validate()) Navigator.of(context).pop(_name.text.trim());
      },
      saveLabel: l10n.save,
      children: [
        const SizedBox(height: 8),
        Center(
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: _name,
            builder: (_, v, __) {
              final t = v.text.trim();
              return Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(colors: [Tk.mint, Tk.teal], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  boxShadow: [BoxShadow(color: Tk.mint.withValues(alpha: 0.4), blurRadius: 26, spreadRadius: -2)],
                ),
                padding: const EdgeInsets.all(3),
                child: Container(
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: Tk.glassFill),
                  alignment: Alignment.center,
                  child: Text(
                    t.isEmpty ? '؟' : t.characters.first.toUpperCase(),
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(color: Tk.mint, fontWeight: FontWeight.w800),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 24),
        GField(
          controller: _name,
          label: ds.yourName,
          icon: LucideIcons.user,
          capitalize: TextCapitalization.words,
          validator: (v) => (v == null || v.trim().isEmpty) ? l10n.requiredField : null,
        ),
      ],
    );
  }
}
