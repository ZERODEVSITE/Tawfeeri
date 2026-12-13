import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  const AppSettings({
    this.localeCode = 'ar',
    this.userName = '',
    this.themeMode = ThemeMode.dark,
    this.onboardingDone = false,
    this.currencyCode = 'EGP',
    this.notifMealPlan = true,
    this.notifExpiry = true,
    this.notifLowStock = true,
    this.notifBudget = true,
    this.notifShopping = true,
  });

  final String localeCode;
  final String userName;
  final ThemeMode themeMode;
  final bool onboardingDone;
  final String currencyCode;
  final bool notifMealPlan;
  final bool notifExpiry;
  final bool notifLowStock;
  final bool notifBudget;
  final bool notifShopping;

  Locale get locale => Locale(localeCode);

  AppSettings copyWith({
    String? localeCode,
    String? userName,
    ThemeMode? themeMode,
    bool? onboardingDone,
    String? currencyCode,
    bool? notifMealPlan,
    bool? notifExpiry,
    bool? notifLowStock,
    bool? notifBudget,
    bool? notifShopping,
  }) =>
      AppSettings(
        localeCode: localeCode ?? this.localeCode,
        userName: userName ?? this.userName,
        themeMode: themeMode ?? this.themeMode,
        onboardingDone: onboardingDone ?? this.onboardingDone,
        currencyCode: currencyCode ?? this.currencyCode,
        notifMealPlan: notifMealPlan ?? this.notifMealPlan,
        notifExpiry: notifExpiry ?? this.notifExpiry,
        notifLowStock: notifLowStock ?? this.notifLowStock,
        notifBudget: notifBudget ?? this.notifBudget,
        notifShopping: notifShopping ?? this.notifShopping,
      );
}

class SettingsRepository {
  static const _kLocale = 'locale_code';
  static const _kUserName = 'user_name';
  static const _kTheme = 'theme_mode';
  static const _kOnboarding = 'onboarding_done';
  static const _kCurrency = 'currency_code';
  static const _kNotifMeal = 'notif_meal';
  static const _kNotifExpiry = 'notif_expiry';
  static const _kNotifLow = 'notif_low';
  static const _kNotifBudget = 'notif_budget';
  static const _kNotifShop = 'notif_shop';

  Future<AppSettings> load() async {
    final sp = await SharedPreferences.getInstance();
    final themeStr = sp.getString(_kTheme) ?? 'dark';
    final theme = switch (themeStr) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    return AppSettings(
      localeCode: sp.getString(_kLocale) ?? 'ar',
      userName: sp.getString(_kUserName) ?? '',
      themeMode: theme,
      onboardingDone: sp.getBool(_kOnboarding) ?? false,
      currencyCode: sp.getString(_kCurrency) ?? 'EGP',
      notifMealPlan: sp.getBool(_kNotifMeal) ?? true,
      notifExpiry: sp.getBool(_kNotifExpiry) ?? true,
      notifLowStock: sp.getBool(_kNotifLow) ?? true,
      notifBudget: sp.getBool(_kNotifBudget) ?? true,
      notifShopping: sp.getBool(_kNotifShop) ?? true,
    );
  }

  Future<void> save(AppSettings s) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_kLocale, s.localeCode);
    await sp.setString(_kUserName, s.userName);
    await sp.setString(
      _kTheme,
      switch (s.themeMode) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      },
    );
    await sp.setBool(_kOnboarding, s.onboardingDone);
    await sp.setString(_kCurrency, s.currencyCode);
    await sp.setBool(_kNotifMeal, s.notifMealPlan);
    await sp.setBool(_kNotifExpiry, s.notifExpiry);
    await sp.setBool(_kNotifLow, s.notifLowStock);
    await sp.setBool(_kNotifBudget, s.notifBudget);
    await sp.setBool(_kNotifShop, s.notifShopping);
  }
}
