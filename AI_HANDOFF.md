# FuelApp — AI Session Handoff

> Keep this file short (~60 lines max). At sign-off, log what was done and compact older notes so the next AI can pick up fast.

## Current State
- **Latest version:** `1.0.2+21` (`pubspec.yaml` & `lib/changelog_data.dart`).
- **Done recently:**
  - `1.0.2+21`: Split `lib/statistics_screen.dart` into 4 full-width localized tabs (`Overview`, `Charts`, `Cars`, `Calendar`) and extracted `_buildPeriodSpendList`; updated `lib/manage_data_screen.dart` tab bar to fit screen width; removed bottom `SizedBox(height: 80)` in `lib/home_screen.dart` so recent logs fit without scrolling.
  - `1.0.1+20`: Consolidated JSON export in `lib/settings_screen.dart` via `FilePicker.saveFile(...)` (`schema_version: 1`, `exported_at`, cancel/error handling).

## Next Up (Recommended Order)
1. **Fix & upgrade charts** (`lib/statistics_screen.dart`):
   - Store per-car dates (`Map<int, List<String>>`) instead of passing global `_consumptionDates` to `_buildMiniChart`.
   - Wire up already-declared `_costPerKmSpots` / `_carCostPerKmSpots`, add `LineTouchData` tooltips, and combine charts with a metric toggle (`Consumption` / `Price/L` / `Cost/km`).
2. **Dynamic insights, car filter & detailed maintenance stats** (`lib/statistics_screen.dart`, `lib/database/database_helper.dart`):
   - Reuse `_loadStatistics()` data for an `All Cars` / single-car filter and a conditional Highlights card (month-over-month spend %, cheapest avg. station, best/worst consumption stop).
   - Add detailed maintenance analytics using `maintenance_stops` (`occurrence`, `companyId`, `totalPrice`, `date`): spend & count breakdown by `occurrence` type and by `company`, avg. cost per service, days since last service, and per-car maintenance stats/charts.
3. **Currency & distance units via `UnitsProvider`** (`lib/providers/`, `lib/main.dart`, UI + `.arb` files):
   - Mirror `LanguageProvider` (`ChangeNotifier` + `SharedPreferences`) with `formatCurrency()` / `formatDistance()` helpers to replace hardcoded `€`, `km`, and `(€)` `.arb` labels (start with display units before adding conversion math).
4. **Local push notifications (TÜV / maintenance)** (`lib/main.dart`, `lib/car_form.dart`, `lib/home_screen.dart`):
   - Use `flutter_local_notifications` + `timezone` (`zonedSchedule` + `AndroidScheduleMode.inexactAllowWhileIdle`) when saving/editing a car's `nextTuev` instead of Android background Dart workers. Requires Gradle core library desugaring and `POST_NOTIFICATIONS` permission.
5. **Google Cloud / Drive backup (later)**:
   - Reuse the versioned JSON export (`schema_version: 1`) from `settings_screen.dart` with Google Sign-In + Drive API / Firebase Storage.
