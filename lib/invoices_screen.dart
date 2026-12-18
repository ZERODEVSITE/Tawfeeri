import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tawfeeri/add_forms.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:tawfeeri/common_widgets.dart';
import 'package:tawfeeri/design_kit.dart';
import 'package:tawfeeri/invoice_edit_screen.dart';
import 'package:tawfeeri/invoice_store.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/native_bridge.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/storage_service.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/tr.dart';

/// True when the public folder can be used; otherwise asks for the permission.
Future<bool> ensureStorageAccess(BuildContext context) async {
  if (await NativeBridge.storageRoot() != null) return true;
  await NativeBridge.requestStorage();
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(tr(context, 'اسمح بالوصول للملفات ثم حاول مرة أخرى', 'Allow file access, then try again')),
    ));
  }
  return false;
}

/// All invoices: photograph, file under a category and browse.
class InvoiceScannerScreen extends ConsumerStatefulWidget {
  const InvoiceScannerScreen({super.key});

  @override
  ConsumerState<InvoiceScannerScreen> createState() => _InvoiceScannerScreenState();
}

class _InvoiceScannerScreenState extends ConsumerState<InvoiceScannerScreen> with WidgetsBindingObserver {
  final _picker = ImagePicker();
  List<Invoice> _invoices = [];
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  bool _monthOnly = false;
  List<String> _categories = [];
  String? _filter;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    final invoices = await InvoiceStore.list();
    final categories = await StorageService.categories();
    if (!mounted) return;
    setState(() {
      _invoices = invoices;
      _categories = categories;
      if (!categories.contains(_filter)) _filter = null;
    });
  }

  void _message(String text) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _add(ImageSource source) async {
    if (!await ensureStorageAccess(context)) return;
    try {
      final photo = await _picker.pickImage(source: source, maxWidth: 2400, imageQuality: 85);
      if (photo == null || !mounted) return;
      final defaults = [
        tr(context, 'بقالة', 'Groceries'),
        tr(context, 'كهرباء', 'Electricity'),
        tr(context, 'مياه', 'Water'),
        tr(context, 'غاز', 'Gas'),
        tr(context, 'أخرى', 'Other'),
      ];
      final details = await showModalBottomSheet<(String, Money?)>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => _DetailsSheet(categories: {...defaults, ..._categories}.toList()),
      );
      if (details == null || !mounted) return;
      final (category, total) = details;
      await InvoiceStore.add(ref.read(budgetRepoProvider), photo: photo.path, category: category, total: total);
      refreshAllData(ref);
      if (!mounted) return;
      _message(tr(context, 'تم حفظ الفاتورة', 'Invoice saved'));
      await _load();
    } catch (_) {
      if (mounted) _message(tr(context, 'تعذّر حفظ الفاتورة', 'Could not save the invoice'));
    }
  }

  String _details(Invoice i) {
    final total = i.total == null ? '' : ' • ${formatMoney(i.total!, context)}';
    return '${i.date.toIso8601String().substring(0, 10)}$total';
  }

  Future<void> _open(Invoice invoice) async {
    final categories = [..._categories];
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => InvoiceEditScreen(invoice: invoice, categories: categories),
    ));
    await _load();
  }

  List<Invoice> _inMonth(DateTime m) =>
      _invoices.where((i) => i.date.year == m.year && i.date.month == m.month).toList();

  Money _sum(List<Invoice> list) => list.fold(Money.zero, (s, i) => s + (i.total ?? Money.zero));

  Widget _summary() {
    final current = _inMonth(_month);
    final total = _sum(current);
    final previous = _sum(_inMonth(DateTime(_month.year, _month.month - 1)));
    final diff = total.minor - previous.minor;
    final byCategory = <String, Money>{};
    for (final i in current) {
      byCategory[i.category] = (byCategory[i.category] ?? Money.zero) + (i.total ?? Money.zero);
    }
    final ranked = byCategory.entries.toList()..sort((a, b) => b.value.minor.compareTo(a.value.minor));
    final compare = diff == 0
        ? tr(context, 'مثل الشهر السابق', 'Same as last month')
        : diff > 0
            ? '${tr(context, 'أكثر من الشهر السابق بـ', 'Up from last month by')} ${formatMoney(Money(diff), context)}'
            : '${tr(context, 'أقل من الشهر السابق بـ', 'Down from last month by')} ${formatMoney(Money(-diff), context)}';
    return GlassCard(
      padding: const EdgeInsets.all(Tk.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: tr(context, 'الشهر السابق', 'Previous month'),
                icon: const Icon(Icons.arrow_back),
                onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1)),
              ),
              Expanded(
                child: Text('${tr(context, 'ملخص شهر', 'Summary')} ${_month.month}/${_month.year}',
                    textAlign: TextAlign.center),
              ),
              IconButton(
                tooltip: tr(context, 'الشهر التالي', 'Next month'),
                icon: const Icon(Icons.arrow_forward),
                onPressed: () => setState(() => _month = DateTime(_month.year, _month.month + 1)),
              ),
            ],
          ),
          Text(formatMoney(total, context),
              textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
          Text('${tr(context, 'عدد الفواتير', 'Invoices')}: ${current.length}', textAlign: TextAlign.center),
          Text(compare, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
          for (final e in ranked)
            Row(children: [Expanded(child: Text(e.key)), Text(formatMoney(e.value, context))]),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(tr(context, 'اعرض فواتير هذا الشهر فقط', 'Show this month only')),
            value: _monthOnly,
            onChanged: (v) => setState(() => _monthOnly = v),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final shown = (_monthOnly ? _inMonth(_month) : _invoices)
        .where((i) => _filter == null || i.category == _filter)
        .toList();
    return GlassPage(
      title: l10n.invoiceScannerTitle,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s32),
        children: [
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _add(ImageSource.camera),
                  icon: const Icon(LucideIcons.camera),
                  label: Text(l10n.pickFromCamera),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _add(ImageSource.gallery),
                  icon: const Icon(LucideIcons.image),
                  label: Text(l10n.pickFromGallery),
                ),
              ),
            ],
          ),
          const SizedBox(height: Tk.s16),
          _summary(),
          const SizedBox(height: Tk.s16),
          Wrap(
            spacing: 8,
            children: [
              for (final c in <String?>[null, ..._categories])
                ChoiceChip(
                  label: Text(c ?? tr(context, 'الكل', 'All')),
                  selected: _filter == c,
                  onSelected: (_) => setState(() => _filter = c),
                ),
            ],
          ),
          const SizedBox(height: Tk.s16),
          if (shown.isEmpty)
            Text(tr(context, 'لا توجد فواتير بعد', 'No invoices yet'), textAlign: TextAlign.center),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.75,
            children: [
              for (final f in shown)
                InkWell(
                  onTap: () => _open(f),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: Image.file(File(f.path), fit: BoxFit.cover, cacheWidth: 500),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(f.category, maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text(_details(f), style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailsSheet extends StatefulWidget {
  const _DetailsSheet({required this.categories});
  final List<String> categories;

  @override
  State<_DetailsSheet> createState() => _DetailsSheetState();
}

class _DetailsSheetState extends State<_DetailsSheet> {
  final _newCtrl = TextEditingController();
  final _totalCtrl = TextEditingController();
  late String _category = widget.categories.first;

  @override
  void dispose() {
    _newCtrl.dispose();
    _totalCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final typed = StorageService.cleanCategory(_newCtrl.text);
    final total = Money.tryParse(_totalCtrl.text);
    Navigator.of(context).pop((
      typed.isEmpty ? _category : typed,
      total != null && total.minor > 0 ? total : null,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        Tk.s16,
        0,
        Tk.s16,
        Tk.s16 +
            (MediaQuery.of(context).viewInsets.bottom > 0
                ? MediaQuery.of(context).viewInsets.bottom
                : MediaQuery.of(context).viewPadding.bottom),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(tr(context, 'اختر التصنيف', 'Choose a category')),
          Wrap(
            spacing: 8,
            children: [
              for (final c in widget.categories)
                ChoiceChip(
                  label: Text(c),
                  selected: _category == c,
                  onSelected: (_) => setState(() => _category = c),
                ),
            ],
          ),
          const SizedBox(height: 10),
          GField(controller: _newCtrl, label: tr(context, 'أو اكتب تصنيفا جديدا', 'Or type a new category')),
          GField(
            controller: _totalCtrl,
            label: tr(context, 'الإجمالي (اختياري، يُسجّل كمصروف)', 'Total (optional, logged as an expense)'),
            keyboard: const TextInputType.numberWithOptions(decimal: true),
          ),
          FilledButton(onPressed: _save, child: Text(tr(context, 'حفظ', 'Save'))),
        ],
      ),
    );
  }
}
