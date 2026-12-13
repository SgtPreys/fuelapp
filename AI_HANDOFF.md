# FuelApp — AI Session Handoff

> Keep this file short (~60 lines max). At sign-off, log what was done and compact older notes so the next AI can pick up fast.

## Current State
- **Latest version:** `1.0.1+20` (`lib/changelog_data.dart`) — `pubspec.yaml` is currently `1.0.1+19` (bump if releasing).
- **Done recently:**
  - `lib/settings_screen.dart`: Consolidated export to a single JSON backup via `FilePicker.saveFile(...)` (supports phone File Explorer, includes `schema_version: 1` & `exported_at`, handles `true` / `null` cancel / `false` error snackbars). Removed duplicate/CSV export code.

## Next Up (Recommended Order)
1. **Redesign `StatisticsScreen` layout** (`lib/statistics_screen.dart`):
   - Split the 903-line scroll view into tabs (`Overview`, `Charts`, `Per Car`, `Calendar`) using `DefaultTabController`.
   - Extract duplicated Monthly/Yearly card strips + `StatisticsAvgCard` modal into one reusable widget.
2. **Fix & upgrade charts** (`lib/statistics_screen.dart`):
   - Store per-car dates (`Map<int, List<String>>`) instead of passing global `_consumptionDates` to `_buildMiniChart`.
   - Wire up already-declared `_costPerKmSpots` / `_carCostPerKmSpots`, add `LineTouchData` tooltips, and combine charts with a metric toggle (`Consumption` / `Price/L` / `Cost/km`).
3. **Dynamic insights & car filter** (`lib/statistics_screen.dart`):
   - Reuse `_loadStatistics()` data for an `All Cars` / single-car filter and a conditional Highlights card (month-over-month spend %, cheapest avg. station, best/worst consumption stop).
4. **Currency & distance units via `UnitsProvider`** (`lib/providers/`, `lib/main.dart`, UI + `.arb` files):
   - Mirror `LanguageProvider` (`ChangeNotifier` + `SharedPreferences`) with `formatCurrency()` / `formatDistance()` helpers to replace hardcoded `€`, `km`, and `(€)` `.arb` labels (start with display units before adding conversion math).
5. **Local push notifications (TÜV / maintenance)** (`lib/main.dart`, `lib/car_form.dart`, `lib/home_screen.dart`):
   - Use `flutter_local_notifications` + `timezone` (`zonedSchedule` + `AndroidScheduleMode.inexactAllowWhileIdle`) when saving/editing a car's `nextTuev` instead of Android background Dart workers. Requires Gradle core library desugaring and `POST_NOTIFICATIONS` permission.
6. **Google Cloud / Drive backup (later)**:
   - Reuse the versioned JSON export (`schema_version: 1`) from `settings_screen.dart` with Google Sign-In + Drive API / Firebase Storage.
