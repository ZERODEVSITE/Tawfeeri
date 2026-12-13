# توفيري | TAWFEERI

تطبيق Flutter (أندرويد) يعمل بدون إنترنت لإدارة ميزانية الطعام، تخطيط الوجبات، المخزون المنزلي، وقوائم التسوق. يدعم العربية (RTL) والإنجليزية.

Offline Flutter app for food budgeting, meal planning, home inventory and shopping lists (Arabic RTL + English).

## Structure

```
lib/      all Dart code + ARB files (flat, one folder)
assets/   seed data, fonts, logos (flat)
test/     unit + widget tests
android/  Android platform (required by Flutter)
.github/  CI workflow
```

## Run

```bash
flutter pub get
flutter run
```

Tested with Flutter 3.35.7 (Dart 3.9), Java 17.

## GitHub Actions

`.github/workflows/flutter-android.yml` runs analyze, tests, and builds a release APK on every push.
Download it from the run's **Artifacts** section (`tawfeeri-release-apk`).

The APK is signed with the debug key. Add your own signing config before publishing to a store.
