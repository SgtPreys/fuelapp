# FuelApp — AI Session Handoff

> Keep this file short (~60 lines max). At sign-off, log what was done and compact older notes so the next AI can pick up fast.

## Current State
- **Latest version:** `1.0.3+25` (bump in `pubspec.yaml` & `lib/changelog_data.dart`).
- **Done recently:**
  - `1.0.3+25`: Material 3 Expressive redesign & UX polish (`ThemeProvider` vibrant blue/orange `ColorScheme.fromSeed`, `CardThemeData`, `TabBarThemeData`, `FilledButtonThemeData`; animated nav pill & squircle `SpeedDial` in `main.dart`; tap-to-edit + tonal icon badges in `home_screen.dart` & `manage_data_screen.dart` with border-only search shimmer; grouped Settings cards; `FilledButton` / `FilledButton.tonalIcon` across all 5 forms; dark-mode contrast fixes in `statistics_avgcardform.dart` & `changelog_screen.dart`; final German `.arb` pass).
  - Earlier (`1.0.2+22`–`1.0.3+24`): Statistics overhaul & full `UnitsProvider` rollout across all screens.

## Next Up (Recommended Order)
1. **Remaining quick polish & unit tests:**
   - **Receipt OCR currencies** (`lib/fuel_form.dart`, `lib/maintenance_form.dart`): Expand `'eur'`/`'€'` keyword matching for `$`/`£`/`CHF`/`Kč`.
   - **Cleanup & unit tests** (`test/`): Remove dead state/commented blocks (`_carTotalDistance`, `_carTotalCost` in `statistics_screen.dart`; commented `Dismissible` in `manage_data_screen.dart`) and add `flutter_test` coverage for `FuelStop`, `UnitsProvider`, and JSON validation.
2. **Local push notifications (TÜV / maintenance)** (`lib/main.dart`, `lib/car_form.dart`, `lib/home_screen.dart`):
   - Schedule via `flutter_local_notifications` + `timezone` (`zonedSchedule` + `AndroidScheduleMode.inexactAllowWhileIdle`) when saving/editing a car's `nextTuev` instead of Android background Dart workers. Requires Gradle core library desugaring and `POST_NOTIFICATIONS` permission.
3. **Odometer mode for fuel stops** (`lib/fuel_form.dart`, `lib/database/database_helper.dart`):
   - Optionally let users enter current odometer reading and auto-calculate trip `distance` from the car's previous stop.
4. **Google Cloud / Drive backup (later)**:
   - Reuse versioned JSON export (`schema_version: 1`) from `settings_screen.dart` with Google Sign-In + Drive API / Firebase Storage.
