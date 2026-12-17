import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/storage_service.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/tr.dart';

/// Round profile picture with the app's mint ring. Shows the saved photo when
/// there is one, otherwise the first letter of the name (or a person icon).
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.path,
    this.initial,
    this.size = 72,
    this.onTap,
    this.showBadge = false,
    this.fallback,
  });

  /// Path of the saved photo; empty means "no photo".
  final String path;

  /// Letter shown when there is no photo.
  final String? initial;
  final double size;
  final VoidCallback? onTap;

  /// Small camera badge that tells the person the picture can be changed.
  final bool showBadge;

  /// Shown instead of the person icon when there is neither photo nor initial.
  final Widget? fallback;

  Widget _placeholder(BuildContext context) {
    if (initial != null && initial!.isNotEmpty) {
      return Text(
        initial!,
        style: TextStyle(color: Tk.mint, fontWeight: FontWeight.w800, fontSize: size * 0.4),
      );
    }
    return fallback ?? Icon(LucideIcons.user, size: size * 0.45, color: Tk.mint);
  }

  @override
  Widget build(BuildContext context) {
    final ring = size * 0.045 < 2.5 ? 2.5 : size * 0.045;
    final inner = size - ring * 2;

    final Widget content = path.isEmpty
        ? _placeholder(context)
        : ClipOval(
            child: Image.file(
              File(path),
              width: inner,
              height: inner,
              fit: BoxFit.cover,
              cacheWidth: (size * 3).round(),
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) => _placeholder(context),
            ),
          );

    final avatar = Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(ring),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(colors: [Tk.mint, Tk.teal], begin: Alignment.topLeft, end: Alignment.bottomRight),
        boxShadow: [BoxShadow(color: Tk.mint.withValues(alpha: 0.4), blurRadius: size * 0.3, spreadRadius: -2)],
      ),
      child: Container(
        decoration: const BoxDecoration(shape: BoxShape.circle, color: Tk.glassFill),
        alignment: Alignment.center,
        child: content,
      ),
    );

    final badgeSize = size * 0.3 < 24 ? 24.0 : size * 0.3;
    final child = Stack(
      clipBehavior: Clip.none,
      children: [
        avatar,
        if (showBadge)
          PositionedDirectional(
            bottom: -2,
            end: -2,
            child: Container(
              width: badgeSize,
              height: badgeSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Tk.mint,
                border: Border.all(color: Tk.bgDeep, width: 2),
              ),
              child: Icon(Icons.photo_camera_rounded, size: badgeSize * 0.55, color: const Color(0xFF03211A)),
            ),
          ),
      ],
    );

    if (onTap == null) return child;
    return GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: child);
  }
}

/// Lets the person take, choose or remove their profile picture. The picture
/// is saved in the Tawfeeri APP/Profile folder and remembered in the settings.
Future<void> changeProfilePhoto(BuildContext context, WidgetRef ref) async {
  final notifier = ref.read(settingsControllerProvider.notifier);
  final current = ref.read(settingsControllerProvider).avatarPath;
  final messenger = ScaffoldMessenger.of(context);
  final failText = tr(context, 'تعذّر حفظ الصورة، حاول مرة أخرى', 'Could not save the photo, please try again');
  final deletedText = tr(context, 'تم حذف الصورة', 'Photo removed');
  final undoText = tr(context, 'تراجع', 'Undo');

  final choice = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: Text(tr(ctx, 'التقاط صورة بالكاميرا', 'Take a photo')),
            onTap: () => Navigator.of(ctx).pop('camera'),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(tr(ctx, 'اختيار من المعرض', 'Choose from gallery')),
            onTap: () => Navigator.of(ctx).pop('gallery'),
          ),
          if (current.isNotEmpty)
            ListTile(
              leading: Icon(Icons.delete_outline, color: Theme.of(ctx).colorScheme.error),
              title: Text(tr(ctx, 'حذف الصورة', 'Remove photo')),
              onTap: () => Navigator.of(ctx).pop('remove'),
            ),
        ],
      ),
    ),
  );
  if (choice == null) return;

  if (choice == 'remove') {
    List<int>? bytes;
    try {
      bytes = await File(current).readAsBytes();
    } on FileSystemException {
      bytes = null; // Nothing left to bring back.
    }
    await StorageService.deleteProfilePhoto(current);
    await notifier.setAvatarPath('');
    if (bytes == null) return;
    messenger.showSnackBar(SnackBar(
      content: Text(deletedText),
      duration: const Duration(seconds: 6),
      action: SnackBarAction(
        label: undoText,
        onPressed: () async {
          final temp = await File('${Directory.systemTemp.path}/tawfeeri_undo_photo').writeAsBytes(bytes!);
          final saved = await StorageService.saveProfilePhoto(temp.path);
          if (saved != null) await notifier.setAvatarPath(saved);
          await temp.delete();
        },
      ),
    ));
    return;
  }

  try {
    final photo = await ImagePicker().pickImage(
      source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    if (photo == null) return;
    final saved = await StorageService.saveProfilePhoto(photo.path);
    if (saved == null) {
      messenger.showSnackBar(SnackBar(content: Text(failText)));
      return;
    }
    await notifier.setAvatarPath(saved);
  } catch (_) {
    messenger.showSnackBar(SnackBar(content: Text(failText)));
  }
}
