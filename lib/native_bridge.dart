import 'package:flutter/services.dart';

/// A file inside the public Tawfeeri folder.
class PublicFile {
  const PublicFile({required this.name, required this.uri, required this.size, required this.modified});
  final String name;
  final String uri;
  final int size;
  final DateTime modified;
}

/// Thin wrapper over the Android MainActivity channel (storage access).
class NativeBridge {
  NativeBridge._();

  static const MethodChannel _channel = MethodChannel('tawfeeri/native');

  /// Path of the public folder, or null when storage access is not granted.
  static Future<String?> storageRoot() async {
    try {
      return await _channel.invokeMethod<String>('storageRoot');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  static Future<void> requestStorage() async {
    try {
      await _channel.invokeMethod<void>('requestStorage');
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }
}
