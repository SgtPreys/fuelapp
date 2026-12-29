// lib/changelog_data.dart

class AppVersionInfo {
  final String version;
  final String title;
  final String description;

  const AppVersionInfo({
    required this.version,
    required this.title,
    required this.description,
  });
}

// Add your newest updates at the top of this list!
const List<AppVersionInfo> appChangelog = [
  AppVersionInfo(
    version: '1.0.4+25',
    title: 'Material 3 Expressive Redesign & Quick UX Upgrades',
    description: '• Refreshed the entire app with a Material 3 Expressive blue & orange theme, softer rounded cards, tonal icon badges, grouped Settings sections, and an animated bottom navigation pill.\n• Added tap-to-edit on Home screen Fuel and Maintenance cards so you can quickly fix entries right from the dashboard.\n• Upgraded the Manage Data search bar with a clean border-only shimmer while typing, and improved Dark Mode contrast across cards and detail views.\n• Completed German translations for remaining Statistics and Settings labels.',
  ),
  AppVersionInfo(
    version: '1.0.3+24',
    title: 'Dynamic Currency, Distance & Volume Units',
    description: '• Wired Currency, Distance, and Fuel Volume settings across Home, Manage Data, Statistics, and detail views so all screens update dynamically.\n• Added a confirmation warning when changing units in Settings to note that existing entries are not converted.\n• Filtered the By-Car pie chart to respect your active vehicle selection.',
  ),
  AppVersionInfo(
    version: '1.0.2+23',
    title: 'Running Cost Fix & Period Distance/Volume Averages',
    description: '• Fixed a bug where vehicle purchase and sale prices were counted twice in Total Running Cost and the Cost Breakdown chart.\n• Added localized Monthly and Yearly average distance and fuel consumption cards to the Statistics Overview.\n• (Provisional, not yet functional) Added Currency, Distance, and Fuel Volume preference selectors in Settings. (note: Changing the Distance Unit will not convert existing log entries, only new entries will use the selected unit.)',
  ),
  AppVersionInfo(
    version: '1.0.2+22',
    title: 'Interactive Charts, Vehicle Filter & Maintenance Insights',
    description: '• Upgraded Statistics charts with interactive touch tooltips, Cost/km tracking, and a customizable Pie Chart with toggleable slices.\n• Added a vehicle filter (Active, All, or individual cars) so sold and retired cars no longer clutter your Overview.\n• Added a Highlights card and detailed Maintenance breakdowns by service type, workshop, and vehicle.\n• Fixed double vibration on the Statistics tab and a crash when switching tabs quickly.',
  ),
  AppVersionInfo(
    version: '1.0.2+21',
    title: 'Redesigned Statistics & Layout Polish',
    description: '• Reorganized the Statistics screen into 4 clean tabs (Overview, Charts, Cars, Calendar) with localized labels.\n• Updated the Manage Data and Statistics tab bars to fit cleanly across the screen width.\n• Tightened spacing on the Home screen so recent logs fit without unnecessary scrolling.',
  ),
  AppVersionInfo(
    version: '1.0.1+20',
    title: 'Added Export/Import Functionality',
    description: '• Added the ability to export and import the database in JSON format.\n• Implemented error handling for export and import operations.',
  ),
  AppVersionInfo(
    version: '1.0.1+19',
    title: 'Added Visibility Field for Stations and Companies',
    description: '• Fixed a bug in the fuel_form.dart and maintenance_form.dart where the visibility was handled in the frontend.',
  ),
  AppVersionInfo(
    version: '1.0.1+18',
    title: 'Started Using Antigravity',
    description: '• Fixed bug in the car_form.dart where the soldDate was not being saved correctly. \n• Fixed bug in the settings_screen.dart where the export functions could crash when error handling.',
  ),
  AppVersionInfo(
    version: '1.0.1+17',
    title: 'Added Version History & Changelog Screen',
    description: '• Added a new changelog screen to display version history and release notes.\n• Implemented a new card layout for displaying changelog entries.',
  ),
  AppVersionInfo(
    version: '1.0.1+16',
    title: 'Added Statistics & Efficiency Metrics',
    description: '• Added a new statistics screen with average spend and efficiency metrics.\n• Implemented a new card layout for displaying statistics.',
  ),
];