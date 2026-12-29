import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fuelapp/database/database_helper.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:convert';
import 'package:provider/provider.dart';
import 'providers/theme_provider.dart';
import 'providers/units_provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'l10n/app_localizations.dart';
import 'providers/language_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'changelog_screen.dart';
import 'models/fuel_stop.dart';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';



class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

void _sendFeedback() async {
  final Uri emailLaunchUri = Uri(
    scheme: 'mailto',
    path: 'maertinshenri@gmail.com', // Replace with your email
    query: encodeQueryParameters(<String, String>{
      'subject': 'Feedback Fuel Expense Tracker',
      'body': 'Hi, I have the following feedback for your app:\n\n',
    }),
  );

  if (await canLaunchUrl(emailLaunchUri)) {
    await launchUrl(emailLaunchUri);
  } else {
    // Handle error (e.g., show a Snackbar)
    print('Could not launch email');
  }
}



// 1. Export as JSON Function
  Future<bool?> _exportAsJson() async {
    try {
      final db = await DatabaseHelper.instance.database;

      final List<Map<String, dynamic>> cars = await db.query('cars');
      final List<Map<String, dynamic>> companies = await db.query('companies');
      final List<Map<String, dynamic>> stations = await db.query('stations');
      final List<Map<String, dynamic>> fuelStops = await db.query('fuel_stops');
      final List<Map<String, dynamic>> maintenanceStops = await db.query('maintenance_stops');

      final Map<String, dynamic> exportData = {
        'schema_version': 1,
        'exported_at': DateTime.now().toIso8601String(),
        'cars': cars,
        'companies': companies,
        'stations': stations,
        'fuel_stops': fuelStops,
        'maintenance_stops': maintenanceStops,
      };

      final String jsonString = jsonEncode(exportData);
      final Uint8List fileBytes = Uint8List.fromList(utf8.encode(jsonString));

      final String? outputPath = await FilePicker.saveFile(
        dialogTitle: 'Save Fuel App Backup',
        fileName: 'fuel_app_backup.json',
        type: FileType.custom,
        allowedExtensions: ['json'],
        bytes: fileBytes,
      );

      if (outputPath == null) {
        return null; // User cancelled / swiped back
      }
      return true;
    } catch (e) {
      debugPrint('Error exporting JSON: $e');
      return false;
    }
  }



String? encodeQueryParameters(Map<String, String> params) {
  return params.entries
      .map((e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
      .join('&');
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _version = '';
  String _buildNumber = '';

  @override
  void initState() {
    super.initState();
    _loadVersionInfo();
  }

  Future<void> _loadVersionInfo() async {
    final info = await PackageInfo.fromPlatform();
    setState(() {
      _version = info.version;
      _buildNumber = info.buildNumber;
    });
  }

  Future<void> _confirmUnitChange(
  BuildContext context,
  VoidCallback applyChange,
) async {
  final bool? confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(AppLocalizations.of(context)!.changeunit),
      content: Text(
        AppLocalizations.of(context)!.changeunittext,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(AppLocalizations.of(context)!.cancel),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(AppLocalizations.of(context)!.change),
        ),
      ],
    ),
  );

  if (confirmed == true) {
    HapticFeedback.mediumImpact();
    applyChange();
  }
}

  @override
  Widget build(BuildContext context) {
    // 1. Get access to the provider
    final themeProvider = Provider.of<ThemeProvider>(context);
    final unitsProvider = Provider.of<UnitsProvider>(context);
    
    // 2. Check if the current mode is dark
    final isDarkMode = themeProvider.themeMode == ThemeMode.dark;
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // --- App Info Section ---
                    // Example for App Info section (lines 165–183):
          Text(
            AppLocalizations.of(context)!.appinfo,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary),
          ).animate().shimmer(duration: 1000.ms, color: Colors.orange),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.person),
                  title: Text(AppLocalizations.of(context)!.createdby),
                  subtitle: const Text("Henri R. Maertins"),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(AppLocalizations.of(context)!.howto),
                  onTap: () { 
                    HapticFeedback.mediumImpact();
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context)!.guidefaqtext), backgroundColor: Colors.green)); },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          
          
          
          //const Divider(),

          // --- DATABASE OPTIONS ---
          Text(AppLocalizations.of(context)!.databasemanagement, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary)).animate().shimmer(duration: 1000.ms, color: Colors.orange),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.file_download, color: Colors.blue),
                  title: Text(AppLocalizations.of(context)!.importdatabase),
                  onTap: () async {
                    
                    HapticFeedback.lightImpact(); // <-- NEW HAPTIC BUMP
                    showDialog(
                      context: context,
                      builder: (BuildContext context) {
                        return AlertDialog(
                          title: Text(AppLocalizations.of(context)!.confirmimport),
                          content: Text(AppLocalizations.of(context)!.confirmimporttext),
                          actions: [
                            TextButton(
                              onPressed: () async {
                                HapticFeedback.mediumImpact(); // <-- NEW HAPTIC BUMP
                                Navigator.of(context).pop();
                              },
                              child: Text(AppLocalizations.of(context)!.cancel),
                            ),
                            ElevatedButton(
                              onPressed: () async {
                                bool success = await DatabaseHelper.instance.importDatabaseFromJson();
                                HapticFeedback.heavyImpact(); // <-- NEW HAPTIC BUMP
                                
                                if (mounted) {
                                  if (success) {
                                    // ignore: use_build_context_synchronously
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(AppLocalizations.of(context)!.importcomplete),
                                        backgroundColor: Colors.green,
                                      ),
                                    );
                                    Navigator.of(context).pop();
                                  } else {
                                    // ignore: use_build_context_synchronously
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(AppLocalizations.of(context)!.importincomplete),
                                        backgroundColor: Colors.red,
                                      ),
                                    );
                                    Navigator.of(context).pop();
                                  }
                                }
                              },
                              child: Text(AppLocalizations.of(context)!.import, style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        );
                      },
                    );
                    
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.upload, color: Colors.green),
                  title: Text(AppLocalizations.of(context)!.exportdatabase),
                  onTap: () async {
                    HapticFeedback.mediumImpact();
                    final messenger = ScaffoldMessenger.of(context);
                    final l10n = AppLocalizations.of(context)!;

                    messenger.showSnackBar(
                      SnackBar(content: Text(l10n.exportingdatabase)),
                    );

                    final bool? result = await _exportAsJson();

                    if (!mounted) return;
                    messenger.hideCurrentSnackBar();

                    if (result == true) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(l10n.exportcomplete),
                          backgroundColor: Colors.green,
                        ),
                      );
                    } else if (result == false) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(l10n.exportfailed),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                    // If result is null, the user cancelled the operation, so we do nothing.
                  },
                ),
                const Divider(height: 1),
                





              ],
            ),
          ),
          Card(
                  child: ExpansionTile(
                    leading: const Icon(Icons.delete_forever, color: Colors.red),
                    title: Text(AppLocalizations.of(context)!.deletedata),
                  children: [
                    ListTile(
                  leading: const Icon(Icons.delete_forever, color: Colors.red),
                  title: Text(AppLocalizations.of(context)!.deletealldata),
                  onTap: () {
                    HapticFeedback.mediumImpact(); // <-- NEW HAPTIC BUMP
                    // Confirmation dialog before deletion
                    showDialog(
                      context: context,
                      builder: (BuildContext context) {
                        return AlertDialog(
                          title: Text(AppLocalizations.of(context)!.confirmdeletion),
                          content: Text(AppLocalizations.of(context)!.confirmdeletiontext),
                          actions: [
                            TextButton(
                              onPressed: () {
                                HapticFeedback.mediumImpact(); // <-- NEW HAPTIC BUMP
                                Navigator.of(context).pop();
                              },
                              child: Text(AppLocalizations.of(context)!.cancel),
                            ),
                            ElevatedButton(
                              onPressed: () async {
                                HapticFeedback.heavyImpact(); // <-- NEW HAPTIC BUMP
                                Navigator.of(context).pop();
                                await DatabaseHelper.instance.clearAllData();
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context)!.databasecleared), backgroundColor: Colors.red));
                              },
                              child: Text(AppLocalizations.of(context)!.delete, style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.ev_station, color: Colors.red),
                  title: Text(AppLocalizations.of(context)!.deleteallfueldata),
                  onTap: () {
                    HapticFeedback.mediumImpact(); // <-- NEW HAPTIC BUMP
                    // Confirmation dialog before deletion
                    showDialog(
                      context: context,
                      builder: (BuildContext context) {
                        return AlertDialog(
                          title: Text(AppLocalizations.of(context)!.confirmdeletion),
                          content: Text(AppLocalizations.of(context)!.confirmdeletiontext),
                          actions: [
                            TextButton(
                              onPressed: () {
                                HapticFeedback.mediumImpact(); // <-- NEW HAPTIC BUMP
                                Navigator.of(context).pop();
                              },
                              child: Text(AppLocalizations.of(context)!.cancel),
                            ),
                            ElevatedButton(
                              onPressed: () async {
                                HapticFeedback.heavyImpact(); // <-- NEW HAPTIC BUMP
                                Navigator.of(context).pop();
                                await DatabaseHelper.instance.clearAllDataFuelstops();
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context)!.databasecleared), backgroundColor: Colors.red));
                              },
                              child: Text(AppLocalizations.of(context)!.delete, style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.build, color: Colors.red),
                  title: Text(AppLocalizations.of(context)!.deleteallmaintenancedata),
                  onTap: () {
                    HapticFeedback.mediumImpact(); // <-- NEW HAPTIC BUMP
                    // Confirmation dialog before deletion
                    showDialog(
                      context: context,
                      builder: (BuildContext context) {
                        return AlertDialog(
                          title: Text(AppLocalizations.of(context)!.confirmdeletion),
                          content: Text(AppLocalizations.of(context)!.confirmdeletiontext),
                          actions: [
                            TextButton(
                              onPressed: () {
                                HapticFeedback.mediumImpact(); // <-- NEW HAPTIC BUMP
                                Navigator.of(context).pop();
                              },
                              child: Text(AppLocalizations.of(context)!.cancel),
                            ),
                            ElevatedButton(
                              onPressed: () async {
                                HapticFeedback.heavyImpact(); // <-- NEW HAPTIC BUMP
                                Navigator.of(context).pop();
                                await DatabaseHelper.instance.clearAllDataMaintenanceStops();
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context)!.databasecleared), backgroundColor: Colors.red));
                              },
                              child: Text(AppLocalizations.of(context)!.delete, style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
          ],),),
          
          
          //const Divider(),
          
          const SizedBox(height: 20),
          Text(AppLocalizations.of(context)!.preferences, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary)).animate().shimmer(duration: 1000.ms, color: Colors.orange),
          const SizedBox(height: 10),
          Card(
            child:
              Column(children: [
                SwitchListTile(
                  title: Text(AppLocalizations.of(context)!.enabledarkmode),
                  secondary: const Icon(Icons.dark_mode),
                  value: isDarkMode,
                  onChanged: (bool value) {
                    // Tell the provider to flip the switch and save it!
                    themeProvider.toggleTheme(value);
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.language),
                  // If you already added "settingsLanguage" to your app_en.arb, 
                  // you can use AppLocalizations.of(context)!.settingsLanguage here!
                  title: Text(AppLocalizations.of(context)!.languagesettings), 
                  trailing: DropdownButton<String>(
                    // We check the current locale to display the correct starting value
                    value: Localizations.localeOf(context).languageCode,
                    underline: const SizedBox(), // Removes the default messy line under the dropdown
                    items: [
                      DropdownMenuItem(
                        value: 'en',
                        child: Text(AppLocalizations.of(context)!.english),
                      ),
                      DropdownMenuItem(
                        value: 'de',
                        child: Text(AppLocalizations.of(context)!.german),
                      ),
                    ],
                    onChanged: (String? newValue) {
                    if (newValue != null) {
                      // Talk to the provider directly
                      Provider.of<LanguageProvider>(context, listen: false)
                          .setLocale(Locale(newValue));
                    }
                    }
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.payments_outlined),
                  title: Text(AppLocalizations.of(context)!.currencyunit),
                  trailing: DropdownButton<String>(
                    value: unitsProvider.currencySymbol,
                    underline: const SizedBox(),
                    items: UnitsProvider.supportedCurrencies.map((symbol) {
                      return DropdownMenuItem(value: symbol, child: Text(symbol));
                    }).toList(),
                    onChanged: (String? newValue) {
                      if (newValue != null && newValue != unitsProvider.currencySymbol) {
                        _confirmUnitChange(context, () => unitsProvider.setCurrencySymbol(newValue));
                      }
                    },
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.straighten),
                  title: Text(AppLocalizations.of(context)!.distanceunit),
                  trailing: DropdownButton<String>(
                    value: unitsProvider.distanceUnit,
                    underline: const SizedBox(),
                    items: UnitsProvider.supportedDistances.map((unit) {
                      return DropdownMenuItem(value: unit, child: Text(unit));
                    }).toList(),
                    onChanged: (String? newValue) {
                      if (newValue != null && newValue != unitsProvider.distanceUnit) {
                        _confirmUnitChange(context, () => unitsProvider.setDistanceUnit(newValue));
                      }
                    },
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.water_drop_outlined),
                  title: Text(AppLocalizations.of(context)!.fuelvolumeunit),
                  trailing: DropdownButton<String>(
                    value: unitsProvider.volumeUnit,
                    underline: const SizedBox(),
                    items: UnitsProvider.supportedVolumes.map((unit) {
                      return DropdownMenuItem(value: unit, child: Text(unit));
                    }).toList(),
                    onChanged: (String? newValue) {
                      if (newValue != null && newValue != unitsProvider.volumeUnit) {
                        _confirmUnitChange(context, () => unitsProvider.setVolumeUnit(newValue));
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          
          
          
          
          
          //const Divider(),
          const SizedBox(height: 20),
          Text(AppLocalizations.of(context)!.system, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary)).animate().shimmer(duration: 1000.ms, color: Colors.orange),
          const SizedBox(height: 10),
          Card(
            child: 
              Column(
                children: [
                  
                  
                  ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: Text(AppLocalizations.of(context)!.appversion), // You can replace this with your localized string
                    trailing: const Icon(Icons.chevron_right), // Shows the user it's clickable
                    subtitle: Text(_version.isEmpty ? 'Loading...' : 'v$_version'),
                    onTap: () {
                      HapticFeedback.mediumImpact();
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const ChangelogScreen()),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  // ListTile(
                  //   leading: const Icon(Icons.email),
                  //   title: Text(AppLocalizations.of(context)!.sendfeedback),
                  //   onTap: () { 
                  //     HapticFeedback.mediumImpact(); // <-- NEW HAPTIC BUMP
                  //     _sendFeedback(); },
                  // ),
                  // const Divider(height: 1),
                  // ListTile(
                  //   leading: const Icon(Icons.account_balance_wallet),
                  //   title: Text(AppLocalizations.of(context)!.senddonation),
                  //   onTap: () {
                  //     HapticFeedback.mediumImpact();
                  //     ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context)!.senddonationtext), backgroundColor: Colors.green));
                  //   },
                  // ),
                  






                ],
           ),
          ),
          const SizedBox(height: 20),
          
          
          
          
          
        ],
      ),
      
    );
  }
}