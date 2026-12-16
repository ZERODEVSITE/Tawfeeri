import 'dart:io';

import 'package:tawfeeri/native_bridge.dart';

/// Keeps invoice photos and backups in /storage/emulated/0/Tawfeeri APP.
/// Every invoice category is a folder inside Invoices.
class StorageService {
  StorageService._();

  static const String invoicesFolder = 'Invoices';
  static const String backupsFolder = 'Backups';
  static const String rootHint = '/storage/emulated/0/Tawfeeri APP';

  static String _two(int v) => v.toString().padLeft(2, '0');

  static String _stamp(DateTime t) =>
      '${t.year}${_two(t.month)}${_two(t.day)}_${_two(t.hour)}${_two(t.minute)}${_two(t.second)}';

  static Future<void> ensureFolders() async {
    await NativeBridge.storageRoot();
  }

  static String cleanCategory(String name) =>
      name.replaceAll(RegExp(r'[\\/:*?"<>|.\n]'), ' ').trim();

  static String _baseName(String path) => path.split('/').last;

  static Future<Directory?> _dir(String sub) async {
    final root = await NativeBridge.storageRoot();
    if (root == null) return null;
    return Directory('$root/$sub').create(recursive: true);
  }

  static Future<List<String>> categories() async {
    try {
      final dir = await _dir(invoicesFolder);
      if (dir == null) return [];
      return [
        await for (final e in dir.list())
          if (e is Directory) _baseName(e.path),
      ]..sort();
    } on FileSystemException {
      return [];
    }
  }

  /// Saves a photo of an invoice under its category. Returns the path, or null.
  static Future<String?> saveInvoiceImage(String imagePath, String category, String total) async {
    try {
      final dir = await _dir('$invoicesFolder/${cleanCategory(category)}');
      if (dir == null) return null;
      final ext = imagePath.toLowerCase().endsWith('.png') ? 'png' : 'jpg';
      final suffix = total.isEmpty ? '' : '__$total';
      final target = '${dir.path}/invoice_${_stamp(DateTime.now())}$suffix.$ext';
      await File(imagePath).copy(target);
      return target;
    } on FileSystemException {
      return null;
    }
  }

  static Future<List<PublicFile>> _files(Directory dir, List<String> extensions) async {
    final out = <PublicFile>[];
    await for (final e in dir.list(recursive: true)) {
      if (e is! File) continue;
      final name = _baseName(e.path);
      if (!extensions.any(name.toLowerCase().endsWith)) continue;
      final stat = await e.stat();
      out.add(PublicFile(name: name, uri: e.path, size: stat.size, modified: stat.modified));
    }
    out.sort((a, b) => b.modified.compareTo(a.modified));
    return out;
  }

  static Future<List<PublicFile>> listInvoices() async {
    try {
      final dir = await _dir(invoicesFolder);
      return dir == null ? [] : await _files(dir, ['.jpg', '.jpeg', '.png']);
    } on FileSystemException {
      return [];
    }
  }

  static String categoryOf(PublicFile file) {
    final parts = file.uri.split('/');
    return parts.length < 2 ? '' : parts[parts.length - 2];
  }

  static Future<void> delete(PublicFile file) async {
    try {
      await File(file.uri).delete();
    } on FileSystemException {
      return;
    }
  }

  /// Writes the backup JSON into the Backups folder. Returns where it went.
  static Future<String?> saveBackup(String json) async {
    try {
      final dir = await _dir(backupsFolder);
      if (dir == null) return null;
      final file = File('${dir.path}/tawfeeri_backup_${_stamp(DateTime.now())}.json');
      await file.writeAsString(json);
      return file.path;
    } on FileSystemException {
      return null;
    }
  }

  static Future<List<PublicFile>> listBackups() async {
    try {
      final dir = await _dir(backupsFolder);
      return dir == null ? [] : await _files(dir, ['.json']);
    } on FileSystemException {
      return [];
    }
  }

  static Future<String?> readBackup(PublicFile file) async {
    try {
      return await File(file.uri).readAsString();
    } on FileSystemException {
      return null;
    }
  }
}
