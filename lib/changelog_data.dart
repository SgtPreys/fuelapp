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