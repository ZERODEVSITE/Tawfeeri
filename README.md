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

## Recipes and kitchen guides

- `assets/recipes.json` holds 215 real recipes with full steps in Arabic and English, grouped in categories
  (breakfast, main dishes, dinner, soups, seafood, salads and sides, bakery, desserts, drinks, snacks) with tags
  (ramadan, kids, healthy, budget, vegetarian, quick, suhoor).
- `assets/reference.json` holds the in-app guides: boiling/grilling times, food storage, knives and doneness,
  cooking glossary, seasonal produce and the measure converter.
- When the catalogue changes, bump `kSeedContentVersion` in `lib/app_database.dart`; existing installs refresh
  their built-in recipes on the next launch without touching user data.

## Ramadan mode

Settings -> Ramadan mode switches the planner to iftar / sweets / suhoor slots and opens the Ramadan screen
(monthly budget tracked from the first day of Ramadan, daily allowance, shortcuts to Ramadan recipes).

## Arabic + English OCR

Invoices are read offline with Tesseract (`ara+eng`). The language data is **not** stored in git: the CI workflow
downloads `ara.traineddata` and `eng.traineddata` into `assets/tessdata/` before building. For a local build run:

```bash
mkdir -p assets/tessdata
curl -L -o assets/tessdata/ara.traineddata https://github.com/tesseract-ocr/tessdata_fast/raw/main/ara.traineddata
curl -L -o assets/tessdata/eng.traineddata https://github.com/tesseract-ocr/tessdata_fast/raw/main/eng.traineddata
```

Without these files the app falls back to the Latin-only ML Kit recogniser.

## Tawfeeri folder on the phone

On first launch the app creates `Download/Tawfeeri/Invoices` and `Download/Tawfeeri/Backups`.
Every scanned invoice photo is saved in the first; backups are saved to (and restored from) the second.

## Voice input

The microphone button in the add-item, add-to-inventory and add-expense forms understands phrases such as
"لبن 2 لتر بـ 40 جنيه" or "bought 2 kg rice for 60". It asks Android for on-device recognition first; for fully
offline use install the Arabic voice pack in the phone's voice settings.


## Design (liquid glass)

Dark and light themes follow the glass design: tokens in `lib/tokens.dart`, theme in `lib/app_theme.dart`, all shared components (GlassCard, GlassBar, GlowBar, AppHeader, ...) in `lib/design_kit.dart`. Every screen is built from those, so a visual change is made once there.
