import 'dart:convert';
import 'dart:io';

import 'package:tawfeeri/budget_repository.dart';
import 'package:tawfeeri/models.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/storage_service.dart';

/// One invoice photo plus its details (kept in a .json file next to the photo).
class Invoice {
  const Invoice({
    required this.path,
    required this.category,
    required this.date,
    this.total,
    this.note = '',
    this.spentAt,
  });

  final String path;
  final String category;
  final DateTime date;
  final Money? total;
  final String note;

  /// The exact time stamp of the linked expense, used to find it again.
  final String? spentAt;
}

class InvoiceStore {
  InvoiceStore._();

  static String _sidecar(String path) => '${path.substring(0, path.lastIndexOf('.'))}.json';

  static Future<List<Invoice>> list() async {
    final files = await StorageService.filesIn(StorageService.invoicesFolder, ['.jpg', '.jpeg', '.png']);
    final out = <Invoice>[];
    for (final f in files) {
      out.add(await _read(f.uri, f.modified));
    }
    out.sort((a, b) => b.date.compareTo(a.date));
    return out;
  }

  static Future<Invoice> _read(String path, DateTime modified) async {
    final parts = path.split('/');
    final category = parts[parts.length - 2];
    try {
      final file = File(_sidecar(path));
      if (await file.exists()) {
        final m = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
        final minor = m['total'] as int?;
        return Invoice(
          path: path,
          category: category,
          date: DateTime.tryParse('${m['date']}') ?? modified,
          total: minor == null ? null : Money(minor),
          note: m['note'] as String? ?? '',
          spentAt: m['spentAt'] as String?,
        );
      }
    } catch (_) {
      // A damaged details file: fall back to what the photo itself tells.
    }
    // Invoices saved by the previous version keep the total in the file name.
    final name = StorageService.baseName(path);
    final stem = name.substring(0, name.lastIndexOf('.'));
    final match = RegExp(r'^invoice_(\d{8})_(\d{6})').firstMatch(stem);
    final taken = match == null ? null : DateTime.tryParse('${match[1]}T${match[2]}');
    return Invoice(
      path: path,
      category: category,
      date: taken ?? modified,
      total: stem.contains('__') ? Money.tryParse(stem.split('__').last) : null,
    );
  }

  static Future<void> _write(Invoice i) => File(_sidecar(i.path)).writeAsString(jsonEncode({
        'total': i.total?.minor,
        'date': i.date.toIso8601String(),
        'note': i.note,
        'spentAt': i.spentAt,
      }));

  static Future<Expense?> _linkedExpense(BudgetRepository repo, Invoice i) async {
    final key = i.spentAt;
    if (key != null) {
      final found = await repo.getExpenses(fromIso: key, toIso: key);
      if (found.isNotEmpty) return found.first;
    }
    final total = i.total;
    if (total == null) return null;
    final label = i.note.isEmpty ? i.category : i.note;
    final same = (await repo.getExpenses())
        .where((e) => e.amount.minor == total.minor && e.note == label)
        .toList();
    // A linked expense whose date was edited: accept it only if unambiguous.
    if (key != null) return same.length == 1 ? same.first : null;
    for (final e in same) {
      final at = DateTime.tryParse(e.spentAt)?.toLocal();
      if (at != null && at.difference(i.date).inMinutes.abs() <= 2) return e;
    }
    return null;
  }

  /// Creates, updates or removes the expense to match [next].
  static Future<String?> _syncExpense(BudgetRepository repo, Expense? old, Invoice next) async {
    final total = next.total;
    if (total == null) {
      if (old?.id != null) await repo.deleteExpense(old!.id!);
      return null;
    }
    final now = DateTime.now();
    final previous = old == null ? null : DateTime.tryParse(old.spentAt)?.toLocal();
    final time = previous ?? now;
    final spentAt = DateTime(next.date.year, next.date.month, next.date.day, time.hour, time.minute,
            time.second, time.millisecond, time.microsecond)
        .toUtc()
        .toIso8601String();
    await repo.saveExpense(Expense(
      id: old?.id,
      amount: total,
      categoryCode: old?.categoryCode ?? 'groceries',
      spentAt: spentAt,
      note: next.note.isEmpty ? next.category : next.note,
      purchaseId: old?.purchaseId,
    ));
    return spentAt;
  }

  static Future<String> _freePath(String category, String fileName) async {
    final dir = await StorageService.directory(
        '${StorageService.invoicesFolder}/${StorageService.cleanCategory(category)}');
    if (dir == null) throw const FileSystemException('No storage access');
    final dot = fileName.lastIndexOf('.');
    var path = '${dir.path}/$fileName';
    for (var n = 2; await File(path).exists(); n++) {
      path = '${dir.path}/${fileName.substring(0, dot)}_$n${fileName.substring(dot)}';
    }
    return path;
  }

  static Future<void> add(
    BudgetRepository repo, {
    required String photo,
    required String category,
    Money? total,
  }) async {
    final ext = photo.toLowerCase().endsWith('.png') ? 'png' : 'jpg';
    final target = await _freePath(category, 'invoice_${StorageService.stamp(DateTime.now())}.$ext');
    await File(photo).copy(target);
    final draft = Invoice(path: target, category: category, date: DateTime.now(), total: total);
    final spentAt = await _syncExpense(repo, null, draft);
    await _write(Invoice(path: target, category: category, date: draft.date, total: total, spentAt: spentAt));
  }

  /// Saves every change: photo, category, total, date and note.
  static Future<void> update(
    BudgetRepository repo,
    Invoice old, {
    required String category,
    required DateTime date,
    required String note,
    Money? total,
    String? newPhoto,
  }) async {
    final expense = await _linkedExpense(repo, old);
    final clean = StorageService.cleanCategory(category);
    var path = old.path;
    if (clean != old.category) {
      path = await _freePath(clean, StorageService.baseName(old.path).replaceAll(RegExp(r'__[^.]*(\.\d+)?'), ''));
      await File(old.path).rename(path);
      final sidecar = File(_sidecar(old.path));
      if (await sidecar.exists()) await sidecar.delete();
    }
    if (newPhoto != null) await File(newPhoto).copy(path);
    final next = Invoice(path: path, category: clean, date: date, total: total, note: note);
    // Keep the old link on disk until the expense is updated.
    await _write(Invoice(path: path, category: clean, date: date, total: total, note: note, spentAt: expense?.spentAt ?? old.spentAt));
    // The expense was changed or removed by hand: never add a second one
    // unless the total itself changed.
    final untouched = expense == null && old.spentAt != null && total?.minor == old.total?.minor;
    final spentAt = untouched ? old.spentAt : await _syncExpense(repo, expense, next);
    await _write(Invoice(path: path, category: clean, date: date, total: total, note: note, spentAt: spentAt));
  }

  /// Deletes an invoice and returns a function that brings it back.
  static Future<Future<void> Function()> delete(BudgetRepository repo, Invoice i, {required bool withExpense}) async {
    final photo = File(i.path);
    final sidecar = File(_sidecar(i.path));
    final bytes = await photo.readAsBytes();
    final details = await sidecar.exists() ? await sidecar.readAsString() : null;
    Expense? removed;
    if (withExpense) {
      final expense = await _linkedExpense(repo, i);
      if (expense?.id != null) {
        await repo.deleteExpense(expense!.id!);
        removed = expense;
      }
    }
    await photo.delete();
    if (await sidecar.exists()) await sidecar.delete();

    final expenseToRestore = removed;
    return () async {
      await photo.writeAsBytes(bytes);
      if (details != null) await sidecar.writeAsString(details);
      if (expenseToRestore != null) await repo.restoreExpense(expenseToRestore);
    };
  }
}
