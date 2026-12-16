import 'package:flutter/services.dart';

/// A file the app saved into the public Tawfeeri folder.
class PublicFile {
  const PublicFile({required this.name, required this.uri, required this.size, required this.modified});
  final String name;
  final String uri;
  final int size;
  final DateTime modified;
}

/// Thin wrapper over the Android MainActivity channel (OCR and public files).
/// Every call returns null/empty instead of throwing, so the app keeps working
/// on platforms (or tests) where the channel is not available.
class NativeBridge {
  NativeBridge._();

  static const MethodChannel _channel = MethodChannel('tawfeeri/native');

  /// Returned by [ocr] when the Tesseract language data is not bundled.
  static const String missingLanguageData = '__MISSING_LANGUAGE_DATA__';

  static Future<String?> ocr(String path, {String langs = 'ara+eng'}) async {
    try {
      return await _channel.invokeMethod<String>('ocr', {'path': path, 'langs': langs});
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Copies [srcPath] into Download/Tawfeeri/[subdir]. Returns a readable
  /// location on success, or null when it could not be saved.
  static Future<String?> saveFile({
    required String srcPath,
    required String name,
    required String subdir,
    required String mime,
  }) async {
    try {
      return await _channel.invokeMethod<String>('saveFile', {
        'srcPath': srcPath,
        'name': name,
        'subdir': subdir,
        'mime': mime,
      });
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  static Future<List<PublicFile>> listFiles(String subdir) async {
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>('listFiles', {'subdir': subdir});
      if (raw == null) return const [];
      final out = <PublicFile>[];
      for (final item in raw) {
        final m = Map<String, dynamic>.from(item as Map);
        out.add(PublicFile(
          name: '${m['name']}',
          uri: '${m['uri']}',
          size: (m['size'] as num?)?.toInt() ?? 0,
          modified: DateTime.fromMillisecondsSinceEpoch((m['modified'] as num?)?.toInt() ?? 0),
        ));
      }
      return out;
    } on MissingPluginException {
      return const [];
    } on PlatformException {
      return const [];
    }
  }

  static Future<Uint8List?> readFile(String uri) async {
    try {
      return await _channel.invokeMethod<Uint8List>('readFile', {'uri': uri});
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
