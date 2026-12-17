import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  const AppSettings({
    this.localeCode = 'ar',
    this.userName = '',
    this.avatarPath = '',
    this.themeMode = ThemeMode.dark,
    this.onboardingDone = false,
    this.currencyCode = 'EGP',
    this.notifMealPlan = true,
    this.notifExpiry = true,
    this.notifLowStock = true,
    this.notifBudget = true,
    this.notifShopping = true,
    this.ramadanMode = false,
    this.ramadanStart = '',
    this.ramadanBudgetMinor = 0,
  });

  final String localeCode;
  final String userName;

  /// Private copy of the profile photo (empty = no photo).
  final String avatarPath;
  final ThemeMode themeMode;
  final bool onboardingDone;
  final String currencyCode;
  final bool notifMealPlan;
  final bool notifExpiry;
  final bool notifLowStock;
  final bool notifBudget;
  final bool notifShopping;

  /// Ramadan mode: iftar / suhoor planning, Ramadan recipes and a dedicated budget.
  final bool ramadanMode;

  /// First day of Ramadan as yyyy-MM-dd (empty until chosen).
  final String ramadanStart;

  /// Ramadan budget for the whole month, in minor units (0 = not set).
  final int ramadanBudgetMinor;

  Locale get locale => Locale(localeCode);

  AppSettings copyWith({
    String? localeCode,
    String? userName,
    String? avatarPath,
    ThemeMode? themeMode,
    bool? onboardingDone,
    String? currencyCode,
    bool? notifMealPlan,
    bool? notifExpiry,
    bool? notifLowStock,
    bool? notifBudget,
    bool? notifShopping,
    bool? ramadanMode,
    String? ramadanStart,
    int? ramadanBudgetMinor,
  }) =>
      AppSettings(
        localeCode: localeCode ?? this.localeCode,
        userName: userName ?? this.userName,
        avatarPath: avatarPath ?? this.avatarPath,
        themeMode: themeMode ?? this.themeMode,
        onboardingDone: onboardingDone ?? this.onboardingDone,
        currencyCode: currencyCode ?? this.currencyCode,
        notifMealPlan: notifMealPlan ?? this.notifMealPlan,
        notifExpiry: notifExpiry ?? this.notifExpiry,
        notifLowStock: notifLowStock ?? this.notifLowStock,
        notifBudget: notifBudget ?? this.notifBudget,
        notifShopping: notifShopping ?? this.notifShopping,
        ramadanMode: ramadanMode ?? this.ramadanMode,
        ramadanStart: ramadanStart ?? this.ramadanStart,
        ramadanBudgetMinor: ramadanBudgetMinor ?? this.ramadanBudgetMinor,
      );
}

class SettingsRepository {
  static const _kLocale = 'locale_code';
  static const _kUserName = 'user_name';
  static const _kAvatar = 'avatar_path';
  static const _kTheme = 'theme_mode';
  static const _kOnboarding = 'onboarding_done';
  static const _kCurrency = 'currency_code';
  static const _kNotifMeal = 'notif_meal';
  static const _kNotifExpiry = 'notif_expiry';
  static const _kNotifLow = 'notif_low';
  static const _kNotifBudget = 'notif_budget';
  static const _kNotifShop = 'notif_shop';
  static const _kRamadanMode = 'ramadan_mode';
  static const _kRamadanStart = 'ramadan_start';
  static const _kRamadanBudget = 'ramadan_budget_minor';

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
      avatarPath: sp.getString(_kAvatar) ?? '',
      themeMode: theme,
      onboardingDone: sp.getBool(_kOnboarding) ?? false,
      currencyCode: sp.getString(_kCurrency) ?? 'EGP',
      notifMealPlan: sp.getBool(_kNotifMeal) ?? true,
      notifExpiry: sp.getBool(_kNotifExpiry) ?? true,
      notifLowStock: sp.getBool(_kNotifLow) ?? true,
      notifBudget: sp.getBool(_kNotifBudget) ?? true,
      notifShopping: sp.getBool(_kNotifShop) ?? true,
      ramadanMode: sp.getBool(_kRamadanMode) ?? false,
      ramadanStart: sp.getString(_kRamadanStart) ?? '',
      ramadanBudgetMinor: sp.getInt(_kRamadanBudget) ?? 0,
    );
  }

  Future<void> save(AppSettings s) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_kLocale, s.localeCode);
    await sp.setString(_kUserName, s.userName);
    await sp.setString(_kAvatar, s.avatarPath);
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
    await sp.setBool(_kRamadanMode, s.ramadanMode);
    await sp.setString(_kRamadanStart, s.ramadanStart);
    await sp.setInt(_kRamadanBudget, s.ramadanBudgetMinor);
  }
}
