# Tawfeeri – Liquid Water UI update

Copy these files over the same paths in the project (only `lib/` is touched, no new dependencies):

- lib/design_kit.dart: new water-glass renderer (thick refractive rim, inner bulge, caustics, gloss, chromatic fringe), drips and beads, jelly press on LiquidCard, water-filled GlowBar, WaterLevelCard, LiquidNavBar (spring droplet)
- lib/app_router.dart: bottom bar now uses LiquidNavBar
- lib/home_dashboard_screen.dart: new header (brand lens + bell + date), dripping hero cards, kitchen stock with water level
- lib/splash_onboarding_screens.dart: new splash (glass stream, ballistic splash, golden water filling the bowl, flood exit)
- lib/common_widgets.dart: Arabic digits everywhere in formatMoney, glass empty state
- lib/app_theme.dart: glass rims on dialogs, sheets, menus, snackbars, gold buttons
