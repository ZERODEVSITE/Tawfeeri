import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tawfeeri/native_bridge.dart';

/// Keeps scanned invoices and backups in a folder that is created
/// automatically on the phone: Download/Tawfeeri/Invoices and
/// Download/Tawfeeri/Backups.
class StorageService {
  StorageService._();

  static const String invoicesFolder = 'Invoices';
  static const String backupsFolder = 'Backups';
  static const String rootHint = 'Download/Tawfeeri';
  static const String _readyKey = 'public_folders_ready_v1';

  static String _two(int v) => v.toString().padLeft(2, '0');

  static String _stamp(DateTime t) =>
      '${t.year}${_two(t.month)}${_two(t.day)}_${_two(t.hour)}${_two(t.minute)}${_two(t.second)}';

  /// Creates the Tawfeeri folders (once) by placing a short README in each.
  static Future<void> ensureFolders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_readyKey) ?? false) return;
      final tmp = await getTemporaryDirectory();
      final notes = <String, String>{
        invoicesFolder: 'هذا المجلد أنشأه تطبيق توفيري تلقائيا، وتُحفظ فيه صور الفواتير التي تصوّرها.\n'
            'This folder was created automatically by Tawfeeri. Photos of invoices you scan are saved here.\n',
        backupsFolder: 'هذا المجلد أنشأه تطبيق توفيري تلقائيا، وتُحفظ فيه النسخ الاحتياطية.\n'
            'This folder was created automatically by Tawfeeri. Your backups are saved here.\n',
      };
      var allSaved = true;
      for (final entry in notes.entries) {
        final file = File('${tmp.path}/tawfeeri_readme_${entry.key}.txt');
        await file.writeAsString(entry.value);
        final saved = await NativeBridge.saveFile(
          srcPath: file.path,
          name: 'README.txt',
          subdir: entry.key,
          mime: 'text/plain',
        );
        if (saved == null) allSaved = false;
      }
      if (allSaved) await prefs.setBool(_readyKey, true);
    } catch (_) {
      // Folders are a convenience; never block the app.
    }
  }

  /// Saves a photo of an invoice. Returns where it was saved, or null.
  static Future<String?> saveInvoiceImage(String imagePath) async {
    try {
      final lower = imagePath.toLowerCase();
      final isPng = lower.endsWith('.png');
      final name = 'invoice_${_stamp(DateTime.now())}.${isPng ? 'png' : 'jpg'}';
      return await NativeBridge.saveFile(
        srcPath: imagePath,
        name: name,
        subdir: invoicesFolder,
        mime: isPng ? 'image/png' : 'image/jpeg',
      );
    } catch (_) {
      return null;
    }
  }

  /// Writes the backup JSON into the Backups folder. Returns where it went.
  static Future<String?> saveBackup(String json) async {
    try {
      final tmp = await getTemporaryDirectory();
      final name = 'tawfeeri_backup_${_stamp(DateTime.now())}.json';
      final file = File('${tmp.path}/$name');
      await file.writeAsString(json);
      return await NativeBridge.saveFile(
        srcPath: file.path,
        name: name,
        subdir: backupsFolder,
        mime: 'application/json',
      );
    } catch (_) {
      return null;
    }
  }

  static Future<List<PublicFile>> listBackups() async {
    final all = await NativeBridge.listFiles(backupsFolder);
    return all.where((f) => f.name.toLowerCase().endsWith('.json')).toList();
  }

  static Future<String?> readBackup(PublicFile file) async {
    final bytes = await NativeBridge.readFile(file.uri);
    if (bytes == null) return null;
    return utf8.decode(bytes);
  }
}
