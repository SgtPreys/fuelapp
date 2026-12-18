# FuelApp — AI Session Handoff

> Keep this file short (~60 lines max). At sign-off, log what was done and compact older notes so the next AI can pick up fast.

## Current State
- **Latest version:** `1.0.2+22` (to bump in `pubspec.yaml` & `lib/changelog_data.dart`).
- **Done recently:**
  - `1.0.2+22`: Completed Statistics overhaul (`lib/statistics_screen.dart`, `lib/database/database_helper.dart`): interactive `LineChart` tooltips + Cost/km + per-car dates, toggleable `PieChart` with `FilterChip` slice exclusion, `Active`/`All`/per-car filter bar, dynamic **Highlights** card, detailed **Maintenance** analytics (by type, workshop, avg cost, per-car service stats), fixed `_buildListTile` double-haptic bug, and added `mounted` guards in `home_screen.dart` & `statistics_screen.dart`.
  - Earlier (`1.0.1+20`–`1.0.2+21`): File-explorer JSON export (`settings_screen.dart`), 4-tab Statistics layout, full-width tab bars, and Home spacing polish.

## Next Up (Recommended Order)
1. **Currency & distance units via `UnitsProvider`** (`lib/providers/`, `lib/main.dart`, UI + `.arb` files):
   - Mirror `LanguageProvider` (`ChangeNotifier` + `SharedPreferences`) with `formatCurrency()` / `formatDistance()` helpers to replace hardcoded `€`, `km`, and `(€)` `.arb` labels (start with display units before adding conversion math).
   - Also check `PieMetric.byCar` in `statistics_screen.dart` if you want it filtered by `allowedCarIds` when `Active` is selected.
2. **Local push notifications (TÜV / maintenance)** (`lib/main.dart`, `lib/car_form.dart`, `lib/home_screen.dart`):
   - Use `flutter_local_notifications` + `timezone` (`zonedSchedule` + `AndroidScheduleMode.inexactAllowWhileIdle`) when saving/editing a car's `nextTuev` instead of Android background Dart workers. Requires Gradle core library desugaring and `POST_NOTIFICATIONS` permission.
3. **Google Cloud / Drive backup (later)**:
   - Reuse the versioned JSON export (`schema_version: 1`) from `settings_screen.dart` with Google Sign-In + Drive API / Firebase Storage.
