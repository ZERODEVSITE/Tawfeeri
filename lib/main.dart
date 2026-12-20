import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/app_database.dart';
import 'package:tawfeeri/auto_backup.dart';
import 'package:tawfeeri/app_theme.dart';
import 'package:tawfeeri/settings_repository.dart';
import 'package:tawfeeri/notification_service.dart';
import 'package:tawfeeri/app_router.dart';
import 'package:tawfeeri/storage_service.dart';
import 'package:tawfeeri/design_kit.dart';
import 'package:tawfeeri/tokens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Draw behind the system bars; AppTheme.overlayFor keeps their colour in sync.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  final db = await AppDatabase.instance();
  final settingsRepo = SettingsRepository();
  final initialSettings = await settingsRepo.load();

  // Creates the Download/Tawfeeri folders on first launch (never blocks startup).
  unawaited(StorageService.ensureFolders());

  WidgetsBinding.instance.addObserver(AutoBackup(db));
  unawaited(AutoBackup.runIfDue(db));

  await NotificationService.instance.init();
  await NotificationService.instance.requestPermissionIfNeeded();
  await NotificationService.instance.runDailyChecks(db);
  unawaited(NotificationService.instance.reschedule(db));
  WidgetsBinding.instance.addObserver(ReminderScheduler(db));

  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        settingsControllerProvider.overrideWith((_) => SettingsController(settingsRepo, initialSettings)),
      ],
      child: const TawfeeriApp(),
    ),
  );
}

class TawfeeriApp extends ConsumerWidget {
  const TawfeeriApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final locale = settings.locale;

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (ctx) => AppL10n.of(ctx).appTitle,
      locale: locale,
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        AppL10n.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.light(locale),
      darkTheme: AppTheme.dark(locale),
      themeMode: settings.themeMode,
      routerConfig: appRouter,
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: AppTheme.overlayFor(Theme.of(context).brightness),
          // Very large system font sizes break fixed-height cards; cap them.
          child: MediaQuery(
            data: mq.copyWith(textScaler: mq.textScaler.clamp(minScaleFactor: 0.9, maxScaleFactor: 1.3)),
            // Tablets, foldables and landscape: keep the content in one
            // comfortable reading column instead of stretching edge to edge.
            child: ValueListenableBuilder<bool>(
              valueListenable: AppChrome.splashActive,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
              builder: (context, splash, column) {
                final dark = Theme.of(context).brightness == Brightness.dark;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOut,
                  color: (splash || dark) ? Tk.bgDark : Tk.bgLight,
                  child: column,
                );
              },
            ),
          ),
        );
      },
    );
  }
}
