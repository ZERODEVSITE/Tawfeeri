import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:tawfeeri/undo.dart';
import 'package:tawfeeri/add_forms.dart';
import 'package:tawfeeri/design_kit.dart';
import 'package:tawfeeri/invoice_store.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/storage_service.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/tr.dart';

/// Edit everything about a saved invoice.
class InvoiceEditScreen extends ConsumerStatefulWidget {
  const InvoiceEditScreen({super.key, required this.invoice, required this.categories});
  final Invoice invoice;
  final List<String> categories;

  @override
  ConsumerState<InvoiceEditScreen> createState() => _InvoiceEditScreenState();
}

class _InvoiceEditScreenState extends ConsumerState<InvoiceEditScreen> {
  late String _category = widget.invoice.category;
  late DateTime _date = widget.invoice.date;
  late final _total = TextEditingController(text: widget.invoice.total == null ? '' : '${widget.invoice.total!.major}');
  late final _note = TextEditingController(text: widget.invoice.note);
  final _newCategory = TextEditingController();
  String? _newPhoto;
  bool _busy = false;

  @override
  void dispose() {
    _total.dispose();
    _note.dispose();
    _newCategory.dispose();
    super.dispose();
  }

  void _message(String text) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _replacePhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: Text(tr(ctx, 'الكاميرا', 'Camera')),
              onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo),
              title: Text(tr(ctx, 'المعرض', 'Gallery')),
              onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    try {
      final photo = await ImagePicker().pickImage(source: source, maxWidth: 2400, imageQuality: 85);
      if (photo != null && mounted) setState(() => _newPhoto = photo.path);
    } catch (_) {
      if (mounted) _message(tr(context, 'تعذّر فتح الصورة', 'Could not open the photo'));
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _save() async {
    final text = _total.text.trim();
    final total = text.isEmpty ? null : Money.tryParse(text);
    if (text.isNotEmpty && (total == null || total.minor <= 0)) {
      _message(tr(context, 'اكتب إجمالي صحيح أو اتركه فارغا', 'Enter a valid total or leave it empty'));
      return;
    }
    final typed = StorageService.cleanCategory(_newCategory.text);
    setState(() => _busy = true);
    try {
      await InvoiceStore.update(
        ref.read(budgetRepoProvider),
        widget.invoice,
        category: typed.isEmpty ? _category : typed,
        date: _date,
        note: _note.text.trim(),
        total: total,
        newPhoto: _newPhoto,
      );
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
      if (!mounted) return;
      refreshAllData(ref);
      _message(tr(context, 'تم حفظ التعديل', 'Changes saved'));
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _message(tr(context, 'تعذّر حفظ التعديل', 'Could not save the changes'));
    }
  }

  Future<void> _delete() async {
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr(ctx, 'حذف الفاتورة؟', 'Delete this invoice?')),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(tr(ctx, 'إلغاء', 'Cancel'))),
          TextButton(onPressed: () => Navigator.of(ctx).pop('photo'), child: Text(tr(ctx, 'حذف الفاتورة فقط', 'Invoice only'))),
          TextButton(onPressed: () => Navigator.of(ctx).pop('all'), child: Text(tr(ctx, 'حذفها مع المصروف', 'With its expense'))),
        ],
      ),
    );
    if (choice == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final messenger = ScaffoldMessenger.of(context);
      final container = ProviderScope.containerOf(context, listen: false);
      final restore =
          await InvoiceStore.delete(ref.read(budgetRepoProvider), widget.invoice, withExpense: choice == 'all');
      if (!mounted) return;
      showUndo(messenger, container, restore);
      refreshAllData(ref);
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _message(tr(context, 'تعذّر الحذف', 'Could not delete'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final photo = File(_newPhoto ?? widget.invoice.path);
    final categories = {...widget.categories, widget.invoice.category}.toList();
    return GlassPage(
      title: tr(context, 'تعديل الفاتورة', 'Edit invoice'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s32),
        children: [
          GestureDetector(
            onTap: () => showDialog<void>(
              context: context,
              builder: (ctx) => Dialog.fullscreen(
                child: Scaffold(
                  appBar: AppBar(),
                  body: InteractiveViewer(maxScale: 5, child: Center(child: Image.file(photo))),
                ),
              ),
            ),
            child: SizedBox(height: 260, child: Image.file(photo, fit: BoxFit.contain)),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton.icon(
                onPressed: _busy ? null : _replacePhoto,
                icon: const Icon(Icons.photo_camera),
                label: Text(tr(context, 'تغيير الصورة', 'Replace photo')),
              ),
              TextButton.icon(
                onPressed: () => Share.shareXFiles([XFile(photo.path)]),
                icon: const Icon(Icons.share),
                label: Text(tr(context, 'مشاركة', 'Share')),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final c in categories)
                ChoiceChip(label: Text(c), selected: _category == c, onSelected: (_) => setState(() => _category = c)),
            ],
          ),
          const SizedBox(height: 10),
          GField(controller: _newCategory, label: tr(context, 'أو تصنيف جديد', 'Or a new category')),
          GField(
            controller: _total,
            label: tr(context, 'الإجمالي', 'Total'),
            keyboard: const TextInputType.numberWithOptions(decimal: true),
          ),
          GField(controller: _note, label: tr(context, 'ملاحظة', 'Note')),
          OutlinedButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_month),
            label: Text(_date.toIso8601String().substring(0, 10)),
          ),
          const SizedBox(height: 10),
          FilledButton(onPressed: _busy ? null : _save, child: Text(tr(context, 'حفظ التعديلات', 'Save changes'))),
          TextButton(onPressed: _busy ? null : _delete, child: Text(tr(context, 'حذف الفاتورة', 'Delete invoice'))),
        ],
      ),
    );
  }
}
