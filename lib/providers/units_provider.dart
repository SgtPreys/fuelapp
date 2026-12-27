import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UnitsProvider with ChangeNotifier {
  static const List<String> supportedCurrencies = ['€', r'$', '£', 'CHF', 'Kč', 'INR'];
  static const List<String> supportedDistances = ['km', 'mi'];
  static const List<String> supportedVolumes = ['L', 'gal'];

  String _currencySymbol = '€';
  String _distanceUnit = 'km';
  String _volumeUnit = 'L';

  String get currencySymbol => _currencySymbol;
  String get distanceUnit => _distanceUnit;
  String get volumeUnit => _volumeUnit;
  String get consumptionUnit => '$_volumeUnit/100$_distanceUnit';

  UnitsProvider() {
    _loadUnitsFromPrefs();
  }

  String formatCurrency(num value, {int decimals = 2}) {
    return '$_currencySymbol${value.toStringAsFixed(decimals)}';
  }

  String formatDistance(num value, {int decimals = 0}) {
    return '${value.toStringAsFixed(decimals)} $_distanceUnit';
  }

  String formatVolume(num value, {int decimals = 1}) {
    return '${value.toStringAsFixed(decimals)} $_volumeUnit';
  }

  Future<void> setCurrencySymbol(String newSymbol) async {
    if (_currencySymbol == newSymbol) return;
    _currencySymbol = newSymbol;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('currencySymbol', newSymbol);
  }

  Future<void> setDistanceUnit(String newUnit) async {
    if (_distanceUnit == newUnit) return;
    _distanceUnit = newUnit;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('distanceUnit', newUnit);
  }

  Future<void> setVolumeUnit(String newUnit) async {
    if (_volumeUnit == newUnit) return;
    _volumeUnit = newUnit;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('volumeUnit', newUnit);
  }

  Future<void> _loadUnitsFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    _currencySymbol = prefs.getString('currencySymbol') ?? '€';
    _distanceUnit = prefs.getString('distanceUnit') ?? 'km';
    _volumeUnit = prefs.getString('volumeUnit') ?? 'L';
    notifyListeners();
  }

  
}