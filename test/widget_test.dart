import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/app_database.dart';
import 'package:tawfeeri/app_theme.dart';
import 'package:tawfeeri/settings_repository.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:tawfeeri/account_other_screens.dart';
import 'package:tawfeeri/design_kit.dart';

void main() {
  sqfliteFfiInit();
  LiquidMotion.enabled = false;

  testWidgets('SettingsScreen switches Arabic RTL to English LTR and Light/Dark theme', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.runAsync(() async {
      final rawDb = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
      final db = await AppDatabase.forTesting(rawDb);
      final controller = SettingsController(
        SettingsRepository(),
        const AppSettings(localeCode: 'ar', onboardingDone: true),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            settingsControllerProvider.overrideWith((_) => controller),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              final s = ref.watch(settingsControllerProvider);
              return MaterialApp(
                locale: s.locale,
                supportedLocales: const [Locale('ar'), Locale('en')],
                localizationsDelegates: const [
                  AppL10n.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                theme: AppTheme.light(s.locale),
                darkTheme: AppTheme.dark(s.locale),
                themeMode: s.themeMode,
                home: const SettingsScreen(),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('الإعدادات'), findsOneWidget);

      await controller.setLocale('en');
      await controller.setThemeMode(ThemeMode.dark);
      await tester.pumpAndSettle();

      expect(find.text('Settings'), findsOneWidget);

      await rawDb.close();
    });
  });
}
