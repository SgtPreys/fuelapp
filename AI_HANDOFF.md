# FuelApp — AI Session Handoff

> Keep this file short (~60 lines max). At sign-off, log what was done and compact older notes so the next AI can pick up fast.

## Current State
- **Latest version:** `1.0.2+24` (bump in `pubspec.yaml` & `lib/changelog_data.dart`).
- **Done recently:**
  - `1.0.2+24`: Completed full `UnitsProvider` rollout across `home_screen.dart`, `manage_data_screen.dart`, `statistics_screen.dart`, `statistics_avgcardform.dart`, and `app_en.arb`/`app_de.arb` (with `app_localizations*.dart` regenerated); added unit-change confirmation dialog in `settings_screen.dart`; filtered `PieMetric.byCar` by `_allowedCarIds` in `statistics_screen.dart`.
  - Earlier (`1.0.2+22`–`1.0.2+23`): Statistics overhaul, Highlights & Maintenance breakdowns, double-counted car spend fix, Monthly/Yearly distance & volume averages, and `UnitsProvider` setup.

## Next Up (Recommended Order)
1. **Quick UX, Material 3 Expressive & `.arb` polish:**
   - **German `.arb` pass** (`lib/l10n/app_en.arb`, `lib/l10n/app_de.arb`): Localize remaining English labels (`Active`, `All`, `Services`, `Avg. Service Cost`, `Change Unit?`, `App Version`, Per-Car tile titles).
   - **Material 3 Expressive pass** (`lib/main.dart`, screens/cards): Adopt `ColorScheme.fromSeed`, expressive typography/shapes, filled/tonal surfaces, and spring-like motion.
   - **Tap-to-edit on Home** (`lib/home_screen.dart`): Add `onTap` on Fuel/Maintenance cards to open `FuelForm` / `MaintenanceForm` (mirroring `manage_data_screen.dart`).
   - **Receipt OCR currencies** (`lib/fuel_form.dart:207`, `lib/maintenance_form.dart:219`): Expand `'eur'`/`'€'` matching for `$`/`£`/`CHF`/`Kč`.
   - **Cleanup & unit tests** (`test/`): Remove dead state/commented blocks (`_carTotalDistance`, `_carTotalCost` in `statistics_screen.dart`; commented `Dismissible` in `manage_data_screen.dart`) and add `flutter_test` coverage for `FuelStop`, `UnitsProvider`, and JSON validation.
2. **Local push notifications (TÜV / maintenance)** (`lib/main.dart`, `lib/car_form.dart`, `lib/home_screen.dart`):
   - Schedule via `flutter_local_notifications` + `timezone` (`zonedSchedule` + `AndroidScheduleMode.inexactAllowWhileIdle`) when saving/editing a car's `nextTuev` instead of Android background Dart workers. Requires Gradle core library desugaring and `POST_NOTIFICATIONS` permission.
3. **Odometer mode for fuel stops** (`lib/fuel_form.dart`, `lib/database/database_helper.dart`):
   - Optionally let users enter current odometer reading and auto-calculate trip `distance` from the car's previous stop.
4. **Google Cloud / Drive backup (later)**:
   - Reuse versioned JSON export (`schema_version: 1`) from `settings_screen.dart` with Google Sign-In + Drive API / Firebase Storage.
