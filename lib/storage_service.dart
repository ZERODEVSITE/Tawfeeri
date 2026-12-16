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

  static String baseName(String path) => _baseName(path);

  static String stamp(DateTime t) => _stamp(t);

  /// The folder [sub] inside the public folder, or null without access.
  static Future<Directory?> directory(String sub) async {
    final root = await NativeBridge.storageRoot();
    if (root == null) return null;
    return Directory('$root/$sub').create(recursive: true);
  }

  static Future<List<String>> categories() async {
    try {
      final dir = await directory(invoicesFolder);
      if (dir == null) return [];
      return [
        await for (final e in dir.list())
          if (e is Directory) _baseName(e.path),
      ]..sort();
    } on FileSystemException {
      return [];
    }
  }

  /// Files under [sub] with one of [extensions], newest first.
  static Future<List<PublicFile>> filesIn(String sub, List<String> extensions) async {
    try {
      final dir = await directory(sub);
      if (dir == null) return [];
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
    } on FileSystemException {
      return [];
    }
  }

  /// Writes the backup JSON into the Backups folder. Returns where it went.
  static Future<String?> saveBackup(String json, {String prefix = 'tawfeeri_backup'}) async {
    try {
      final dir = await directory(backupsFolder);
      if (dir == null) return null;
      final file = File('${dir.path}/${prefix}_${_stamp(DateTime.now())}.json');
      await file.writeAsString(json);
      return file.path;
    } on FileSystemException {
      return null;
    }
  }

  static Future<List<PublicFile>> listBackups() => filesIn(backupsFolder, ['.json']);

  static Future<String?> readBackup(PublicFile file) async {
    try {
      return await File(file.uri).readAsString();
    } on FileSystemException {
      return null;
    }
  }
}
