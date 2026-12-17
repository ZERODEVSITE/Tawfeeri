import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:tawfeeri/native_bridge.dart';

/// Keeps invoice photos and backups in /storage/emulated/0/Tawfeeri APP.
/// Every invoice category is a folder inside Invoices; the profile photo
/// lives in Profile.
class StorageService {
  StorageService._();

  static const String invoicesFolder = 'Invoices';
  static const String backupsFolder = 'Backups';
  static const String profileFolder = 'Profile';
  static const String _profileFile = 'profile.jpg';
  static const String rootHint = '/storage/emulated/0/Tawfeeri APP';

  static String _two(int v) => v.toString().padLeft(2, '0');

  static String _stamp(DateTime t) =>
      '${t.year}${_two(t.month)}${_two(t.day)}_${_two(t.hour)}${_two(t.minute)}${_two(t.second)}';

  static Future<void> ensureFolders() async {
    await NativeBridge.storageRoot();
    try {
      await directory(profileFolder);
    } on FileSystemException {
      // No storage access yet: the folder is created later, when it is granted.
    }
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

  // ───────────────────────────── Profile photo ─────────────────────────────

  /// Saves [sourcePath] as the profile photo.
  ///
  /// Two copies are written: one inside the public Tawfeeri APP/Profile folder
  /// (when storage access is granted) and one private copy that the app always
  /// reads from, so the photo never breaks if the permission is later revoked.
  /// Returns the private copy's path, or null if the photo could not be saved.
  static Future<String?> saveProfilePhoto(String sourcePath) async {
    try {
      final source = File(sourcePath);
      if (!await source.exists()) return null;
      final bytes = await source.readAsBytes();
      if (bytes.isEmpty) return null;

      final docs = await getApplicationDocumentsDirectory();
      final privateDir = await Directory('${docs.path}/profile').create(recursive: true);
      await for (final e in privateDir.list()) {
        if (e is File) {
          try {
            await e.delete();
          } on FileSystemException {
            // An old copy that cannot be removed is harmless.
          }
        }
      }
      // A new name per photo, so Flutter never shows a cached older picture.
      final privateFile = File('${privateDir.path}/profile_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await privateFile.writeAsBytes(bytes, flush: true);

      try {
        final publicDir = await directory(profileFolder);
        if (publicDir != null) {
          await File('${publicDir.path}/$_profileFile').writeAsBytes(bytes, flush: true);
        }
      } on FileSystemException {
        // The private copy is enough; the public one is a convenience.
      }
      return privateFile.path;
    } on FileSystemException {
      return null;
    }
  }

  /// Removes the profile photo from both the private and the public folder.
  static Future<void> deleteProfilePhoto(String? privatePath) async {
    if (privatePath != null && privatePath.isNotEmpty) {
      try {
        await File(privatePath).delete();
      } on FileSystemException {
        // Already gone.
      }
    }
    try {
      final publicDir = await directory(profileFolder);
      if (publicDir == null) return;
      final file = File('${publicDir.path}/$_profileFile');
      if (await file.exists()) await file.delete();
    } on FileSystemException {
      // No access: nothing more to clean up.
    }
  }

  /// Brings back a photo kept in the public folder (for example after the app
  /// was reinstalled). Returns the new private path, or null if there is none.
  static Future<String?> restoreProfilePhoto() async {
    try {
      final publicDir = await directory(profileFolder);
      if (publicDir == null) return null;
      final file = File('${publicDir.path}/$_profileFile');
      if (!await file.exists()) return null;
      return saveProfilePhoto(file.path);
    } on FileSystemException {
      return null;
    }
  }
}
