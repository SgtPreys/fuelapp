# FuelApp — AI Session Handoff

> Keep this file short (~60 lines max). At sign-off, log what was done and compact older notes so the next AI can pick up fast.

## Current State
- **Latest version:** `1.0.2+22` (`pubspec.yaml` & `lib/changelog_data.dart`).
- **Done recently:**
  - Started `UnitsProvider`: `lib/providers/units_provider.dart` (`currencySymbol`, `distanceUnit`, `volumeUnit` [`L`/`gal`], `consumptionUnit`, `formatCurrency()`, `formatDistance()`, `formatVolume()`), registered in `lib/main.dart`, and localized Currency, Distance & Volume dropdowns in `lib/settings_screen.dart` (`app_en.arb`/`app_de.arb`).
  - `1.0.2+22`: Statistics overhaul (`lib/statistics_screen.dart`, `lib/database/database_helper.dart`) + `mounted` guards (`home_screen.dart`, `statistics_screen.dart`).

## Next Up (Recommended Order)
1. **Finish `UnitsProvider` rollout across UI & `.arb` files:**
   - **How:** Import `provider` + `providers/units_provider.dart`, read `final units = Provider.of<UnitsProvider>(context);` in `build()`, and replace hardcoded `€`/`km`/`L`/`L/100km` with `units.formatCurrency(...)`, `units.formatDistance(...)`, `units.formatVolume(...)`, `units.currencySymbol`, `units.distanceUnit`, `units.volumeUnit`.
   - **Files left to update:**
     1. `lib/home_screen.dart` (lines 170–233: fuel & maintenance cards)
     2. `lib/manage_data_screen.dart` (fuel, maintenance, station, company, car tiles)
     3. `lib/statistics_screen.dart` (stat cards, `_buildListTile`, pie legend, LineChart `unit`/segments, `_buildPeriodSpendList`, calendar events; store raw `cheapestStation` name + avg double instead of baking `'€'` in `_recomputeFilteredStats()`, and format in `_buildHighlightsCard()`)
     4. `lib/statistics_avgcardform.dart` (lines 61–115; swap `Icons.euro` → `Icons.payments_outlined`)
     5. `lib/l10n/app_en.arb` & `lib/l10n/app_de.arb` (`drivendistance`, `price`, `chartconsumption`, `chartpriceperliter`, `costperkm` → remove hardcoded units & run `flutter gen-l10n`)
     6. *(Optional)* `lib/fuel_form.dart:207` & `lib/maintenance_form.dart:219` (OCR receipt currency keywords)
   - Also filter `PieMetric.byCar` in `statistics_screen.dart` by `allowedCarIds` when `Active` is selected.
2. **Local push notifications (TÜV / maintenance)** (`lib/main.dart`, `lib/car_form.dart`, `lib/home_screen.dart`):
   - Schedule via `flutter_local_notifications` + `timezone` (`zonedSchedule` + `AndroidScheduleMode.inexactAllowWhileIdle`) on car save/edit; requires Gradle desugaring + `POST_NOTIFICATIONS`.
3. **Google Cloud / Drive backup (later)**:
   - Reuse versioned JSON export (`schema_version: 1`) from `settings_screen.dart` with Google Sign-In + Drive API / Firebase Storage.
