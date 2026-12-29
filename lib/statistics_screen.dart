import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'database/database_helper.dart';
import 'package:table_calendar/table_calendar.dart';
import 'dart:math' as math;
import 'l10n/app_localizations.dart';
import 'package:intl/intl.dart';
import 'statistics_avgcardform.dart';
import 'package:provider/provider.dart';
import 'providers/units_provider.dart';

enum ChartMetric { consumption, pricePerLiter, costPerKm }
enum PieMetric { costSplit, byCar, maintenanceType, byStation }

class _PieSlice {
  final String label;
  final double value;
  final Color color;
  const _PieSlice(this.label, this.value, this.color);
}
class _MaintSummary {
  int count = 0;
  double total = 0.0;
}

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}
  
  
class _StatisticsScreenState extends State<StatisticsScreen> {
  bool _isLoading = true;
  
  double _totalFuelCost = 0.0;
  double _totalMaintenanceCost = 0.0;
  double _totalDistance = 0.0;
  double _totalLiters = 0.0;

  double _totalCarSpend = 0.0; 
  double _totalCarIncome = 0.0;
  
  List<FlSpot> _consumptionSpots = []; 
  List<String> _consumptionDates = [];
  List<FlSpot> _priceSpots = []; 
  List<String> _priceDates = [];

  List<FlSpot> _costPerKmSpots = [];
  List<String> _costPerKmDates = [];

  Map<int, List<FlSpot>> _carConsumptionSpots = {};
  Map<int, List<FlSpot>> _carPriceSpots = {};
  Map<int, List<FlSpot>> _carCostPerKmSpots = {};

  ChartMetric _selectedMetric = ChartMetric.pricePerLiter;

  Map<int, List<String>> _carConsumptionDates = {};
  Map<int, List<String>> _carPriceDates = {};
  Map<int, List<String>> _carCostPerKmDates = {};

  PieMetric _selectedPieMetric = PieMetric.costSplit;
  int _touchedPieIndex = -1;
  final Set<String> _excludedPieLabels = {};
  Map<String, double> _maintByType = {};
  Map<String, double> _fuelByStation = {};

  // -1 = Active cars only (default), 0 = All cars, > 0 = specific carId
  int _selectedCarFilter = -1;
  List<Map<String, dynamic>> _allCars = [];
  List<Map<String, dynamic>> _allFuelStops = [];
  List<Map<String, dynamic>> _allMaintStops = [];

  int _maintCount = 0;
  double _avgMaintCost = 0.0;
  int? _daysSinceLastMaint;
  Map<String, _MaintSummary> _maintSummaryByType = {};
  Map<String, _MaintSummary> _maintSummaryByCompany = {};

  double? _momChangePct;
  String? _momLabel;
  Set<int> _allowedCarIds = {};
  String? _cheapestStationName;
  double? _cheapestStationAvg;
  double? _bestConsumptionValue;
  String? _bestConsumptionDate;
  String? bestName;
  String? bestAvg;


  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  Map<DateTime, List<Map<String, dynamic>>> _calendarEvents = {};

  List<Map<String, dynamic>> _getEventsForDay(DateTime day) {
    // Convert the day being checked to our UTC format
    final normalizedDay = DateTime.utc(day.year, day.month, day.day);
    return _calendarEvents[normalizedDay] ?? [];
  }

  List<Map<String, dynamic>> _carStats = [];
  Map<int, double> _carTotalDistance = {};
  Map<int, double> _carTotalCost = {};
    
  List<Map<String, dynamic>> _monthlySpendList = [];
  double _avgFuelMonthly = 0.0;
  double _avgMaintMonthly = 0.0;
  double _avgTotalMonthly = 0.0;
  double _avgDistanceMonthly = 0.0;
  double _avgLitersMonthly = 0.0;
  List<Map<String, dynamic>> _yearlySpendList = [];
  double _avgFuelYearly = 0.0;
  double _avgMaintYearly = 0.0;
  double _avgTotalYearly = 0.0;
  double _avgDistanceYearly = 0.0;
  double _avgLitersYearly = 0.0;


  @override
  void initState() {
    super.initState();
    _loadStatistics();
  }

  Future<void> _loadStatistics() async {
    final cars = await DatabaseHelper.instance.getAllCars();
    final carStats = await DatabaseHelper.instance.getStatsPerCar();
    final db = await DatabaseHelper.instance.database;

    final allFuelStops = await db.rawQuery('''
      SELECT f.*, s.name as stationName 
      FROM fuel_stops f 
      LEFT JOIN stations s ON f.stationId = s.id
      ORDER BY f.date ASC
    ''');

    final allMaintStops = await db.rawQuery('''
      SELECT m.*, c.name as companyName 
      FROM maintenance_stops m 
      LEFT JOIN companies c ON m.companyId = c.id
      ORDER BY m.date ASC
    ''');

    _allCars = cars;
    _carStats = carStats;
    _allFuelStops = allFuelStops;
    _allMaintStops = allMaintStops;

    _recomputeFilteredStats();
  }

    void _recomputeFilteredStats() {
    // 1. Determine which car IDs match the selected filter
    final Set<int> allowedCarIds = {};
    for (var car in _allCars) {
      final int id = car['id'] as int;
      final String status = (car['status'] ?? 'Active').toString();
      if (_selectedCarFilter == -1 && status == 'Active') {
        allowedCarIds.add(id);
      } else if (_selectedCarFilter == 0) {
        allowedCarIds.add(id);
      } else if (_selectedCarFilter == id) {
        allowedCarIds.add(id);
      }
    }

    final filteredCars = _allCars.where((c) => allowedCarIds.contains(c['id'])).toList();
    final filteredFuel = _allFuelStops.where((f) => allowedCarIds.contains(f['carId'])).toList();
    final filteredMaint = _allMaintStops.where((m) => allowedCarIds.contains(m['carId'])).toList();

    // 2. Totals from filtered fuel, maintenance, and cars
    double totalFuelCost = 0.0;
    double totalDistance = 0.0;
    double totalLiters = 0.0;
    for (var f in filteredFuel) {
      totalFuelCost += (f['totalPrice'] as num?)?.toDouble() ?? 0.0;
      totalDistance += (f['distance'] as num?)?.toDouble() ?? 0.0;
      totalLiters += (f['liters'] as num?)?.toDouble() ?? 0.0;
    }

    double totalMaintCost = 0.0;
    for (var m in filteredMaint) {
      totalMaintCost += (m['totalPrice'] as num?)?.toDouble() ?? 0.0;
    }

    double totalCarSpend = 0.0;
    double totalCarIncome = 0.0;
    for (var c in filteredCars) {
      totalCarSpend += (c['boughtPrice'] as num?)?.toDouble() ?? 0.0;
      totalCarIncome += (c['soldPrice'] as num?)?.toDouble() ?? 0.0;
    }

    // 3. Build Monthly & Yearly maps from filtered lists
    final Map<String, Map<String, dynamic>> monthlyMap = {};
    final Map<String, Map<String, dynamic>> yearlyMap = {};

    void addPeriod(String? dateStr, {double fuel = 0, double maint = 0, double carSpend = 0, double carIncome = 0, double dist = 0, double lit = 0}) {
      if (dateStr == null || dateStr.trim().length < 7) return;
      final monthKey = dateStr.substring(0, 7);
      final yearKey = dateStr.substring(0, 4);

      monthlyMap.putIfAbsent(monthKey, () => {
        'monthYear': monthKey, 'fuelSpend': 0.0, 'maintSpend': 0.0,
        'carSpend': 0.0, 'carIncome': 0.0, 'distance': 0.0, 'liters': 0.0, 'totalSpend': 0.0,
      });
      yearlyMap.putIfAbsent(yearKey, () => {
        'year': yearKey, 'fuelSpend': 0.0, 'maintSpend': 0.0,
        'carSpend': 0.0, 'carIncome': 0.0, 'distance': 0.0, 'liters': 0.0, 'totalSpend': 0.0,
      });

      for (final m in [monthlyMap[monthKey]!, yearlyMap[yearKey]!]) {
        m['fuelSpend'] += fuel;
        m['maintSpend'] += maint;
        m['carSpend'] += carSpend;
        m['carIncome'] += carIncome;
        m['distance'] += dist;
        m['liters'] += lit;
        m['totalSpend'] = m['fuelSpend'] + m['maintSpend'] + m['carSpend'] - m['carIncome'];
      }
    }

    for (var f in filteredFuel) {
      addPeriod(
        f['date']?.toString(),
        fuel: (f['totalPrice'] as num?)?.toDouble() ?? 0.0,
        dist: (f['distance'] as num?)?.toDouble() ?? 0.0,
        lit: (f['liters'] as num?)?.toDouble() ?? 0.0,
      );
    }
    for (var m in filteredMaint) {
      addPeriod(
        m['date']?.toString(),
        maint: (m['totalPrice'] as num?)?.toDouble() ?? 0.0,
      );
    }
    for (var c in filteredCars) {
      addPeriod(c['boughtDate']?.toString(), carSpend: (c['boughtPrice'] as num?)?.toDouble() ?? 0.0);
      addPeriod(c['soldDate']?.toString(), carIncome: (c['soldPrice'] as num?)?.toDouble() ?? 0.0);
    }

    final monthlyData = monthlyMap.values.toList()
      ..sort((a, b) => (b['monthYear'] as String).compareTo(a['monthYear'] as String));
    final yearlyData = yearlyMap.values.toList()
      ..sort((a, b) => (b['year'] as String).compareTo(a['year'] as String));

  //1. --- PER-CAR & GLOBAL CHARTS LOGIC ---
    Map<int, List<FlSpot>> tempCarCSpots = {};
    Map<int, List<FlSpot>> tempCarPSpots = {};
    Map<int, List<FlSpot>> tempCarCostSpots = {};
    Map<int, List<String>> tempCarCDates = {};
    Map<int, List<String>> tempCarPDates = {};
    Map<int, List<String>> tempCarCostDates = {};

    List<FlSpot> cSpots = [];
    List<FlSpot> pSpots = [];
    List<FlSpot> costSpots = [];
    List<String> tempConsumptionDates = [];
    List<String> tempPriceDates = [];
    List<String> tempCostDates = [];

    for (var row in filteredFuel) {
      int carId = row['carId'] as int;
      double l = (row['liters'] as num?)?.toDouble() ?? 0;
      double d = (row['distance'] as num?)?.toDouble() ?? 0;
      double p = (row['totalPrice'] as num?)?.toDouble() ?? 0;

      String formattedDate = "";
      final parsedDate = row['date'] != null ? DateTime.tryParse(row['date'].toString()) : null;
      if (parsedDate != null) {
        formattedDate =
            "${parsedDate.day.toString().padLeft(2, '0')}.${parsedDate.month.toString().padLeft(2, '0')}.${parsedDate.year.toString().padLeft(2, '0')}";
      }

      tempCarCSpots.putIfAbsent(carId, () => []);
      tempCarPSpots.putIfAbsent(carId, () => []);
      tempCarCostSpots.putIfAbsent(carId, () => []);
      tempCarCDates.putIfAbsent(carId, () => []);
      tempCarPDates.putIfAbsent(carId, () => []);
      tempCarCostDates.putIfAbsent(carId, () => []);

      if (l > 0 && d > 0) {
        final double val = (l / d) * 100;
        tempCarCSpots[carId]!.add(FlSpot(tempCarCSpots[carId]!.length.toDouble(), val));
        tempCarCDates[carId]!.add(formattedDate);

        cSpots.add(FlSpot(cSpots.length.toDouble(), val));
        tempConsumptionDates.add(formattedDate);
      }
      if (l > 0 && p > 0) {
        final double val = p / l;
        tempCarPSpots[carId]!.add(FlSpot(tempCarPSpots[carId]!.length.toDouble(), val));
        tempCarPDates[carId]!.add(formattedDate);

        pSpots.add(FlSpot(pSpots.length.toDouble(), val));
        tempPriceDates.add(formattedDate);
      }
      if (p > 0 && d > 0) {
        final double val = p / d;
        tempCarCostSpots[carId]!.add(FlSpot(tempCarCostSpots[carId]!.length.toDouble(), val));
        tempCarCostDates[carId]!.add(formattedDate);

        costSpots.add(FlSpot(costSpots.length.toDouble(), val));
        tempCostDates.add(formattedDate);
      }
    }

    final Map<String, double> tempMaintByType = {};
    for (var m in filteredMaint) {
      final String type = (m['occurrence'] ?? 'Other').toString().trim();
      final double price = (m['totalPrice'] as num?)?.toDouble() ?? 0.0;
      if (price > 0) {
        tempMaintByType[type] = (tempMaintByType[type] ?? 0.0) + price;
      }
    }

    final Map<String, double> tempFuelByStation = {};
    for (var f in filteredFuel) {
      final String station = (f['stationName'] ?? 'Unknown').toString().trim();
      final double price = (f['totalPrice'] as num?)?.toDouble() ?? 0.0;
      if (price > 0) {
        tempFuelByStation[station] = (tempFuelByStation[station] ?? 0.0) + price;
      }
    }

    // --- DETAILED MAINTENANCE ANALYTICS ---
    final Map<String, _MaintSummary> tempTypeSummary = {};
    final Map<String, _MaintSummary> tempCompanySummary = {};
    DateTime? latestMaintDate;

    for (var m in filteredMaint) {
      final type = (m['occurrence'] ?? 'Other').toString().trim();
      final company = (m['companyName'] ?? 'Unknown').toString().trim();
      final price = (m['totalPrice'] as num?)?.toDouble() ?? 0.0;

      tempTypeSummary.putIfAbsent(type, () => _MaintSummary());
      tempTypeSummary[type]!.count++;
      tempTypeSummary[type]!.total += price;

      tempCompanySummary.putIfAbsent(company, () => _MaintSummary());
      tempCompanySummary[company]!.count++;
      tempCompanySummary[company]!.total += price;

      final parsed = m['date'] != null ? DateTime.tryParse(m['date'].toString()) : null;
      if (parsed != null && (latestMaintDate == null || parsed.isAfter(latestMaintDate))) {
        latestMaintDate = parsed;
      }
    }

    // --- DYNAMIC HIGHLIGHTS ---
    double? momPct;
    String? momLabel;
    if (monthlyData.length >= 2) {
      final curr = (monthlyData[0]['totalSpend'] as num?)?.toDouble() ?? 0.0;
      final prev = (monthlyData[1]['totalSpend'] as num?)?.toDouble() ?? 0.0;
      if (prev > 0) {
        momPct = ((curr - prev) / prev) * 100;
        momLabel = '${monthlyData[0]['monthYear']} vs ${monthlyData[1]['monthYear']}';
      }
    }

    // Weighted avg €/L per station (only show if >= 2 stations)
    final Map<String, List<double>> stationTotals = {}; // [priceSum, literSum]
    double? bestCons;
    String? bestConsDate;

    for (var f in filteredFuel) {
      final l = (f['liters'] as num?)?.toDouble() ?? 0.0;
      final d = (f['distance'] as num?)?.toDouble() ?? 0.0;
      final p = (f['totalPrice'] as num?)?.toDouble() ?? 0.0;

      if (l > 0 && p > 0 && f['stationName'] != null) {
        final name = f['stationName'].toString();
        stationTotals.putIfAbsent(name, () => [0.0, 0.0]);
        stationTotals[name]![0] += p;
        stationTotals[name]![1] += l;
      }
      if (l > 0 && d > 0) {
        final cons = (l / d) * 100;
        if (bestCons == null || cons < bestCons) {
          bestCons = cons;
          bestConsDate = f['date']?.toString().split(' ').first;
        }
      }
    }
    

    String? bestName;
    double? bestAvg;
    if (stationTotals.length >= 2) {
      stationTotals.forEach((name, sums) {
        final avg = sums[0] / sums[1];
        if (bestAvg == null || avg < bestAvg!) {
          bestAvg = avg;
          bestName = name;
        }
      });
    }

    
    // 3. --- MONTHLY AVERAGES LOGIC ---
    double avgFuelMonthly = 0.0;
    double avgMaintMonthly = 0.0;
    double avgTotalMonthly = 0.0;
    _avgDistanceMonthly = 0.0;
    _avgLitersMonthly = 0.0;

    if (monthlyData.isNotEmpty) {
      double totalFuel = 0.0;
      double totalMaint = 0.0;
      double totalDist = 0.0;
      double totalLit = 0.0;
      
      // We must loop through 'monthlyData' here, NOT '_monthlySpendList'
      for (var monthData in monthlyData) {
        totalFuel += (monthData['fuelSpend'] as num?)?.toDouble() ?? 0.0;
        totalMaint += (monthData['maintSpend'] as num?)?.toDouble() ?? 0.0;
        totalDist += (monthData['distance'] as num?)?.toDouble() ?? 0.0;
        totalLit += (monthData['liters'] as num?)?.toDouble() ?? 0.0;
      }
      
      avgFuelMonthly = totalFuel / monthlyData.length;
      avgMaintMonthly = totalMaint / monthlyData.length;
      avgTotalMonthly = avgFuelMonthly + avgMaintMonthly;
      _avgDistanceMonthly = totalDist / monthlyData.length;
      _avgLitersMonthly = totalLit / monthlyData.length;
    }

    // --- YEARLY AVERAGES LOGIC ---- 
    double avgFuelY = 0.0;
    double avgMaintY = 0.0;
    double avgTotalY = 0.0;
    _avgDistanceYearly = 0.0;
    _avgLitersYearly = 0.0;

    if (yearlyData.isNotEmpty) {
      double totalFuel = 0.0;
      double totalMaint = 0.0;
      double totalDist = 0.0;
      double totalLit = 0.0;
      
      // We must loop through 'yearlyData' here, NOT '_yearlySpendList'
      for (var yearData in yearlyData) { 
        totalFuel += (yearData['fuelSpend'] as num?)?.toDouble() ?? 0.0;
        totalMaint += (yearData['maintSpend'] as num?)?.toDouble() ?? 0.0;
        totalDist += (yearData['distance'] as num?)?.toDouble() ?? 0.0;
        totalLit += (yearData['liters'] as num?)?.toDouble() ?? 0.0;
      }
      
      avgFuelY = totalFuel / yearlyData.length;
      avgMaintY = totalMaint / yearlyData.length;
      avgTotalY = avgFuelY + avgMaintY;
      _avgDistanceYearly = totalDist / yearlyData.length;
      _avgLitersYearly = totalLit / yearlyData.length;
    }


    // 4. --- CALENDAR EVENTS LOGIC ---
    Map<DateTime, List<Map<String, dynamic>>> tempEvents = {};

    DateTime normalizeDate(String dateStr) {
      final parsed = DateTime.parse(dateStr);
      return DateTime.utc(parsed.year, parsed.month, parsed.day); 
    }

    for (var f in filteredFuel) {
      if (f['date'] != null) {
        final date = normalizeDate(f['date'].toString());
        tempEvents.putIfAbsent(date, () => []);
        tempEvents[date]!.add({...f, 'type': 'Fuel'}); 
      }
    }
    
    for (var m in filteredMaint) {
      if (m['date'] != null) {
        final date = normalizeDate(m['date'].toString());
        tempEvents.putIfAbsent(date, () => []);
        tempEvents[date]!.add({...m, 'type': 'Maintenance'});
      }
    }

    // 5. --- UPDATE THE UI STATE ---
    if (!mounted) return;
    setState(() {
      _totalFuelCost = totalFuelCost;
      _totalDistance = totalDistance;
      _totalLiters = totalLiters;
      _totalMaintenanceCost = totalMaintCost;

      _costPerKmSpots = costSpots;
      _costPerKmDates = tempCostDates;

      _carCostPerKmSpots = tempCarCostSpots;
      _carConsumptionDates = tempCarCDates;
      _carPriceDates = tempCarPDates;
      _carCostPerKmDates = tempCarCostDates;

      _maintByType = tempMaintByType;
      _fuelByStation = tempFuelByStation;

      _maintCount = filteredMaint.length;
      _avgMaintCost = filteredMaint.isNotEmpty ? totalMaintCost / filteredMaint.length : 0.0;
      _daysSinceLastMaint = latestMaintDate != null
          ? DateTime.now().difference(latestMaintDate).inDays
          : null;
      _maintSummaryByType = tempTypeSummary;
      _maintSummaryByCompany = tempCompanySummary;
      _momChangePct = momPct;
      _momLabel = momLabel;
      _allowedCarIds = allowedCarIds;
      _cheapestStationName = bestName;
      _cheapestStationAvg = bestAvg;
      _bestConsumptionValue = bestCons;
      _bestConsumptionDate = bestConsDate;
      
      // NEW: Save the calculated car totals to the screen's state!
      _totalCarSpend = totalCarSpend;
      _totalCarIncome = totalCarIncome;  
      
      _consumptionSpots = cSpots;
      _priceSpots = pSpots;
      
      // Save our safely extracted dates!
      _consumptionDates = tempConsumptionDates;
      _priceDates = tempPriceDates;
      
      
      _monthlySpendList = monthlyData;
      _yearlySpendList = yearlyData;
      _avgFuelMonthly = avgFuelMonthly;
      _avgMaintMonthly = avgMaintMonthly;
      _avgTotalMonthly = avgTotalMonthly;
      _avgFuelYearly = avgFuelY;
      _avgMaintYearly = avgMaintY;
      _avgTotalYearly = avgTotalY;
      
      _carConsumptionSpots = tempCarCSpots;
      _carPriceSpots = tempCarPSpots;
      
      _calendarEvents = tempEvents;
      _isLoading = false;
    });
  }

  

  @override
  Widget build(BuildContext context) {
    final units = Provider.of<UnitsProvider>(context);
    
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    //final totalRunningCost = _totalFuelCost + _totalMaintenanceCost; 
    // Find where totalRunningCost is defined in your build method and add the car spend/income
    double totalRunningCost = _totalFuelCost + _totalMaintenanceCost + _totalCarSpend - _totalCarIncome;
    double avgConsumption = _totalDistance > 0 && _totalLiters > 0 ? (_totalLiters / _totalDistance) * 100 : 0.0;
    double costPerKm = _totalDistance > 0 ? totalRunningCost / _totalDistance : 0.0;

        return DefaultTabController(
      length: 4,
      child: Column(
        children: [
          TabBar(
            //isScrollable: false,
            //tabAlignment: TabAlignment.start,
            // labelColor: Colors.blue,
            // unselectedLabelColor: Colors.grey,
            // indicatorColor: Colors.blue,
            tabs: [
              Tab(icon: const Icon(Icons.dashboard, color: Colors.blue), text: AppLocalizations.of(context)!.overview),
              Tab(icon: Icon(Icons.show_chart, color: Colors.green), text: AppLocalizations.of(context)!.charts),
              Tab(icon: const Icon(Icons.directions_car, color: Colors.indigo), text: AppLocalizations.of(context)!.cars),
              Tab(icon: const Icon(Icons.calendar_month, color: Colors.purple), text: AppLocalizations.of(context)!.calendar),
            ],
          ),
          _buildCarFilterBar(),
          Expanded(
            child: TabBarView(
              children: [
                _buildOverviewTab(context, totalRunningCost, avgConsumption, costPerKm),
                _buildChartsTab(context),
                _buildPerCarTab(context),
                _buildCalendarTab(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPerCarTab(BuildContext context) {
    final units = Provider.of<UnitsProvider>(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- PER-CAR STATISTICS ---
            Text(AppLocalizations.of(context)!.performancepervehicle, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue)).animate().shimmer(duration: 1000.ms, color: Colors.orange),
            const SizedBox(height: 10),
            if (_carStats.isEmpty)
              Card(child: Padding(padding: EdgeInsets.all(16.0), child: Text(AppLocalizations.of(context)!.nocarsavailable)))
            else
              ..._carStats.map((car) {
                // 1. Grab the specific ID for this car
                int carId = car['id'] ?? car['carId'] ?? 0; // Fallback to 0 if neither is available
                
                return Card(
                  child: ExpansionTile(
                    
                    title: Text(car['carName'], style: const TextStyle(fontWeight: FontWeight.bold)),
                    children: [
                      _buildListTile(AppLocalizations.of(context)!.totalfuelconsumed, units.formatVolume((car['totalLiters'] ?? 0) as num)),
                      _buildListTile(AppLocalizations.of(context)!.totaldistance, units.formatDistance((car['totalDistance'] ?? 0) as num)),
                      _buildListTile(AppLocalizations.of(context)!.totalfuelspent, units.formatCurrency((car['totalFuelCost'] ?? 0) as num)),
                      _buildListTile(AppLocalizations.of(context)!.totalmaintspent, units.formatCurrency((car['totalMaintenanceCost'] ?? 0) as num)),
                      _buildListTile(AppLocalizations.of(context)!.maintstops, '${car['maintCount'] ?? 0}'),
                      _buildListTile(AppLocalizations.of(context)!.avgmaintstop, units.formatCurrency(((car['avgMaintCost'] as num?)?.toDouble() ?? 0.0) as num)),
                      if (car['lastMaintDate'] != null && car['lastMaintDate'].toString().isNotEmpty)
                      _buildListTile(AppLocalizations.of(context)!.lastservice, car['lastMaintDate'].toString().split(' ').first),
                      _buildListTile(AppLocalizations.of(context)!.totalrunningcost, units.formatCurrency(((car['totalFuelCost'] ?? 0) + (car['totalMaintenanceCost'] ?? 0) + (car['boughtPrice'] ?? 0) - (car['soldPrice'] ?? 0)) as num)),
                      const Divider(),
                      
                      // ADD THIS NEW LINE:
                      Builder(builder: (context) {
                        //double totalCost = (car['totalFuelCost'] ?? 0) + (car['totalMaintenanceCost'] ?? 0);
                        // If you want Cost Per KM to include the car price too:
                        double totalCost = (car['totalFuelCost'] ?? 0) + (car['totalMaintenanceCost'] ?? 0) + (car['boughtPrice'] ?? 0) - (car['soldPrice'] ?? 0);
                        double totalDist = (car['totalDistance'] ?? 0);
                        double costPerKm = totalDist > 0 ? (totalCost / totalDist) : 0.0;
                        
                        return _buildListTile(AppLocalizations.of(context)!.costperkm, '${units.formatCurrency(costPerKm)} / ${units.distanceUnit}');
                      }),

                      const Divider(),
                      _buildListTile(AppLocalizations.of(context)!.avgpricel, units.formatCurrency((car['avgPricePerLiter'] ?? 0) as num)),
                      _buildListTile(AppLocalizations.of(context)!.avgcoststop, units.formatCurrency((car['avgCostPerStop'] ?? 0) as num)),
                      _buildListTile(AppLocalizations.of(context)!.avglitersstop, units.formatVolume((car['avgLitersPerStop'] ?? 0) as num)),
                      _buildListTile(AppLocalizations.of(context)!.avgdiststop, units.formatDistance((car['avgDistancePerStop'] ?? 0) as num)),
                      _buildListTile(AppLocalizations.of(context)!.avgconsumption, '${((car['avgConsumption'] ?? 0) as num).toStringAsFixed(2)} ${units.consumptionUnit}'),
                      const Divider(),
                      
                      // 2. Use carId instead of car here!
                      _buildMiniChart(
                        AppLocalizations.of(context)!.chartconsumption,
                        _carConsumptionSpots[carId] ?? [],
                        _carConsumptionDates[carId] ?? [],
                        Colors.blue,
                        units.consumptionUnit,
                      ),
                      _buildMiniChart(
                        AppLocalizations.of(context)!.chartpriceperliter,
                        _carPriceSpots[carId] ?? [],
                        _carPriceDates[carId] ?? [],
                        Colors.green,
                        '${units.currencySymbol}/${units.volumeUnit}',
                      ),
                      _buildMiniChart(
                        AppLocalizations.of(context)!.costperkm,
                        _carCostPerKmSpots[carId] ?? [],
                        _carCostPerKmDates[carId] ?? [],
                        Colors.purple,
                        '${units.currencySymbol}/${units.distanceUnit}',
                      ),
                      const SizedBox(height: 10),
                    ],
                  ),
                );
              }), // Replaced the => with {} and a return statement
            const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildOverviewTab(
    BuildContext context,
    double totalRunningCost,
    double avgConsumption,
    double costPerKm,
  ) {
    final units = Provider.of<UnitsProvider>(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHighlightsCard(),
          // --- HIGH LEVEL AGGREGATES ---
          Text(AppLocalizations.of(context)!.totalcosts, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue)).animate().shimmer(duration: 1000.ms, color: Colors.orange),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _buildStatCard(AppLocalizations.of(context)!.totalrunningcost, units.formatCurrency(totalRunningCost), Icons.account_balance_wallet, Colors.teal)),
              const SizedBox(width: 10),
              Expanded(child: _buildStatCard(AppLocalizations.of(context)!.totaldistance, units.formatDistance(_totalDistance), Icons.add_road, Colors.indigo)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _buildStatCard(AppLocalizations.of(context)!.fuelcosts, units.formatCurrency(_totalFuelCost), Icons.ev_station, Colors.blue)),
              const SizedBox(width: 10),
              Expanded(child: _buildStatCard(AppLocalizations.of(context)!.maintenance, units.formatCurrency(_totalMaintenanceCost), Icons.build, Colors.orange)),
            ],
          ),

          const SizedBox(height: 30),
          // --- UPDATED: Efficiency Grid ---
          Text(AppLocalizations.of(context)!.efficiencyandaverages, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue)).animate().shimmer(duration: 1000.ms, color: Colors.orange),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _buildStatCard(AppLocalizations.of(context)!.avgconsumption, '${avgConsumption.toStringAsFixed(2)} ${units.consumptionUnit}', Icons.speed, Colors.green)),
              const SizedBox(width: 10),
              Expanded(child: _buildStatCard(AppLocalizations.of(context)!.costperkm, units.formatCurrency(costPerKm), Icons.query_stats, Colors.purple)),
            ],
          ),
          const SizedBox(height: 30),
          _buildMaintenanceBreakdownCard(),
          const SizedBox(height: 30),
                    // New Split Average Cards
        
          
        ],
      ),
    );
  }
  
  Widget _buildCalendarTab(BuildContext context) {
    final units = Provider.of<UnitsProvider>(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           Padding(
            padding: EdgeInsets.only(top: 24.0, bottom: 8.0),
            child: Text(AppLocalizations.of(context)!.expensecalender, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue)),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                children: [
                  TableCalendar(
                    firstDay: DateTime.utc(2000, 1, 1), // Earliest possible date
                    lastDay: DateTime.utc(2050, 12, 31), // Latest possible date
                    focusedDay: _focusedDay,
                    selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                    eventLoader: _getEventsForDay, // This puts the dots under the days
                    startingDayOfWeek: StartingDayOfWeek.monday, // Optional: Starts week on Monday
                    calendarStyle: const CalendarStyle(
                      todayDecoration: BoxDecoration(color: Colors.blueGrey, shape: BoxShape.circle),
                      selectedDecoration: BoxDecoration(color: Colors.blue, shape: BoxShape.circle),
                    ),
                    headerStyle: const HeaderStyle(
                      formatButtonVisible: false, // Hides the "2 weeks" / "month" toggle button
                      titleCentered: true,
                    ),
                    onDaySelected: (selectedDay, focusedDay) {
                      setState(() {
                        _selectedDay = selectedDay;
                        _focusedDay = focusedDay; // update focused day as well
                      });
                    },
                    calendarBuilders: CalendarBuilders(
                      markerBuilder: (context, date, events) {
                        if (events.isEmpty) return const SizedBox(); // No events, no dots

                        // Check the list of events for this specific day
                        bool hasFuel = events.any((event) => (event as Map)['type'] == 'Fuel');
                        bool hasMaint = events.any((event) => (event as Map)['type'] == 'Maintenance');

                        // Draw a row of colored dots at the bottom of the date cell
                        return Positioned(
                          bottom: 4, // Push it slightly up from the absolute bottom
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (hasFuel)
                                Container(
                                  margin: const EdgeInsets.symmetric(horizontal: 1.5),
                                  width: 7,
                                  height: 7,
                                  decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.blue),
                                ),
                              if (hasMaint)
                                Container(
                                  margin: const EdgeInsets.symmetric(horizontal: 1.5),
                                  width: 7,
                                  height: 7,
                                  decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.orange),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                    // ---------------------------------------------
                  ),
                  
                  // --- LIST OF EVENTS FOR SELECTED DAY ---
                  if (_selectedDay != null && _getEventsForDay(_selectedDay!).isNotEmpty) ...[
                    const Divider(),
                    ..._getEventsForDay(_selectedDay!).map((event) {
                      bool isFuel = event['type'] == 'Fuel';
                      return ListTile(
                        leading: Icon(
                          isFuel ? Icons.local_gas_station : Icons.build,
                          color: isFuel ? Colors.blue : Colors.orange,
                        ),
                        title: Text(isFuel ? AppLocalizations.of(context)!.fuelstop : AppLocalizations.of(context)!.maintenance),
                        subtitle: Text(isFuel 
                            ? '${units.formatVolume((event['liters'] ?? 0) as num)} • ${units.formatDistance((event['distance'] ?? 0) as num)}\nat ${event['stationName'] ?? 'Station Unknown'}'
                            : '${event['occurrence'] ?? 'Other'}\nat ${event['companyName'] ?? 'Company Unknown'}'),
                        trailing: Text(
                          '${units.formatCurrency((event['totalPrice'] ?? 0) as num)}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      );
                    }).toList(),
                  ] else if (_selectedDay != null) ...[
                     Padding(
                       padding: EdgeInsets.all(16.0),
                       child: Text(AppLocalizations.of(context)!.noexpensesonthisday, style: TextStyle(color: Colors.grey)),
                     )
                  ]
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          // --- UPDATED: MONTHLY SPEND HORIZONTAL LIST ---
          Text(AppLocalizations.of(context)!.monthlyspend, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue)).animate().shimmer(duration: 1000.ms, color: Colors.orange),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _buildStatCard(AppLocalizations.of(context)!.avgmonthlyfuel, units.formatCurrency(_avgFuelMonthly), Icons.ev_station, Colors.blue)),
              const SizedBox(width: 10),
              Expanded(child: _buildStatCard(AppLocalizations.of(context)!.avgmonthlymaint, units.formatCurrency(_avgMaintMonthly), Icons.build, Colors.orange)),
              const SizedBox(width: 10),
              Expanded(child: _buildStatCard(AppLocalizations.of(context)!.avgmonthlytotal, units.formatCurrency(_avgTotalMonthly), Icons.calendar_month, Colors.teal)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _buildStatCard(AppLocalizations.of(context)!.avgmonthlydistance, '${units.formatDistance(_avgDistanceMonthly)}', Icons.route, Colors.indigo)),
              const SizedBox(width: 10),
              Expanded(child: _buildStatCard(AppLocalizations.of(context)!.avgmonthlyvolume, '${units.formatVolume(_avgLitersMonthly)}', Icons.water_drop, Colors.lightBlue)),
            ],
          ),
          const SizedBox(height: 10),
          _buildPeriodSpendList(_monthlySpendList, 'monthYear'),
          const SizedBox(height: 30),

          //Yearly Spend area 
          Text(AppLocalizations.of(context)!.yearlyspend, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue)).animate().shimmer(duration: 1000.ms, color: Colors.orange),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _buildStatCard(AppLocalizations.of(context)!.avgyearlyfuel, units.formatCurrency(_avgFuelYearly), Icons.ev_station, Colors.blue)),
              const SizedBox(width: 10),
              Expanded(child: _buildStatCard(AppLocalizations.of(context)!.avgyearlymaint, units.formatCurrency(_avgMaintYearly), Icons.build, Colors.orange)),
              const SizedBox(width: 10),
              Expanded(child: _buildStatCard(AppLocalizations.of(context)!.avgyearlytotal, units.formatCurrency(_avgTotalYearly), Icons.calendar_today, Colors.teal)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _buildStatCard(AppLocalizations.of(context)!.avgyearlydistance, '${units.formatDistance(_avgDistanceYearly)}', Icons.route, Colors.indigo)),
              const SizedBox(width: 10),
              Expanded(child: _buildStatCard(AppLocalizations.of(context)!.avgyearlyvolume, '${units.formatVolume(_avgLitersYearly)}', Icons.water_drop, Colors.lightBlue)),
            ],
          ),
          const SizedBox(height: 10),
          _buildPeriodSpendList(_yearlySpendList, 'year'),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
  List<_PieSlice> _getPieSlices(AppLocalizations l10n) {
    const palette = [
      Colors.blue,
      Colors.orange,
      Colors.teal,
      Colors.purple,
      Colors.green,
      Colors.pink,
      Colors.amber,
    ];

    final List<_PieSlice> slices = [];
    switch (_selectedPieMetric) {
      case PieMetric.costSplit:
        if (_totalFuelCost > 0) slices.add(_PieSlice(l10n.fuel, _totalFuelCost, const Color.fromRGBO(33, 150, 243, 1)));
        if (_totalMaintenanceCost > 0) slices.add(_PieSlice(l10n.maintenance, _totalMaintenanceCost, const Color.fromRGBO(255, 152, 0, 1)));
        if (_totalCarSpend > 0) slices.add(_PieSlice(l10n.carspend, _totalCarSpend, Colors.pink));
      case PieMetric.byCar:
        for (int i = 0; i < _carStats.length; i++) {
          final car = _carStats[i];
          if (!_allowedCarIds.contains(car['id'] ?? car['carId'])) continue;
          final spend = ((car['totalFuelCost'] as num?)?.toDouble() ?? 0.0) +
              ((car['totalMaintenanceCost'] as num?)?.toDouble() ?? 0.0);
          if (spend > 0) {
            slices.add(_PieSlice(car['carName'].toString(), spend, palette[i % palette.length]));
          }
        }
      case PieMetric.maintenanceType:
        final entries = _maintByType.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
        for (int i = 0; i < entries.length; i++) {
          slices.add(_PieSlice(entries[i].key, entries[i].value, palette[i % palette.length]));
        }
      case PieMetric.byStation:
        final entries = _fuelByStation.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
        for (int i = 0; i < entries.length; i++) {
          slices.add(_PieSlice(entries[i].key, entries[i].value, palette[i % palette.length]));
        }
    }
    return slices;
  }

  Widget _buildPieChartCard(List<_PieSlice> allSlices) {
    final units = Provider.of<UnitsProvider>(context);
    final allTotal = allSlices.fold<double>(0.0, (sum, s) => sum + s.value);
    if (allSlices.isEmpty || allTotal <= 0) {
      return Card(
        
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Center(
            child: Text(
              AppLocalizations.of(context)!.nodatayet,
              style: const TextStyle(color: Colors.grey),
            ),
          ),
        ),
      );
    }

    final visibleSlices =
        allSlices.where((s) => !_excludedPieLabels.contains(s.label)).toList();
    final visibleTotal =
        visibleSlices.fold<double>(0.0, (sum, s) => sum + s.value);

    return Card(
      
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            SizedBox(
              height: 200,
              child: visibleSlices.isEmpty || visibleTotal <= 0
                  ? Center(
                      child: Text(
                        AppLocalizations.of(context)!.nodatayet,
                        style: const TextStyle(color: Colors.grey),
                      ),
                    )
                  : PieChart(
                      PieChartData(
                        sectionsSpace: 2,
                        centerSpaceRadius: 38,
                        pieTouchData: PieTouchData(
                          touchCallback: (event, response) {
                            setState(() {
                              if (!event.isInterestedForInteractions ||
                                  response?.touchedSection == null) {
                                _touchedPieIndex = -1;
                                return;
                              }
                              _touchedPieIndex =
                                  response!.touchedSection!.touchedSectionIndex;
                            });
                          },
                        ),
                        sections: List.generate(visibleSlices.length, (i) {
                          final s = visibleSlices[i];
                          final pct = (s.value / visibleTotal) * 100;
                          final isTouched = i == _touchedPieIndex;
                          return PieChartSectionData(
                            color: s.color,
                            value: s.value,
                            radius: isTouched ? 58 : 50,
                            showTitle: pct >= 6,
                            title: '${pct.toStringAsFixed(0)}%',
                            titleStyle: TextStyle(
                              fontSize: isTouched ? 14 : 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          );
                        }),
                      ),
                    ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: allSlices.map((s) {
                final isIncluded = !_excludedPieLabels.contains(s.label);
                final pct = (isIncluded && visibleTotal > 0)
                    ? (s.value / visibleTotal) * 100
                    : 0.0;
                final formattedVal = units.formatCurrency(s.value, decimals: 0);
                final labelText = isIncluded
                    ? '${s.label}: $formattedVal (${pct.toStringAsFixed(0)}%)'
                    : '${s.label}: $formattedVal';

                return FilterChip(
                  selected: isIncluded,
                  showCheckmark: false,
                  avatar: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: isIncluded ? s.color : Colors.grey,
                      shape: BoxShape.circle,
                    ),
                  ),
                  label: Text(
                    labelText,
                    style: TextStyle(
                      fontSize: 12,
                      decoration: isIncluded ? null : TextDecoration.lineThrough,
                    ),
                  ),
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _excludedPieLabels.remove(s.label);
                      } else {
                        _excludedPieLabels.add(s.label);
                      }
                      _touchedPieIndex = -1;
                    });
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHighlightsCard() {
    final units = Provider.of<UnitsProvider>(context);
    
    final items = <Widget>[];

    if (_momChangePct != null && _momLabel != null) {
      final isUp = _momChangePct! > 0;
      items.add(ListTile(
        dense: true,
        leading: Icon(
          isUp ? Icons.trending_up : Icons.trending_down,
          color: isUp ? Colors.red : Colors.green,
        ),
        title: Text(AppLocalizations.of(context)!.monthlyspendvs(_momLabel!)),
        trailing: Text(
          '${isUp ? '+' : ''}${_momChangePct!.toStringAsFixed(0)}%',
          style: TextStyle(fontWeight: FontWeight.bold, color: isUp ? Colors.red : Colors.green),
        ),
      ));
    }
    if (_cheapestStationName != null && _cheapestStationAvg != null) {
      items.add(ListTile(
        dense: true,
        leading: const Icon(Icons.local_gas_station, color: Colors.teal),
        title: Text(AppLocalizations.of(context)!.cheapeststation),
        trailing: Text(
          '$_cheapestStationName (${units.formatCurrency(_cheapestStationAvg!)}/${units.volumeUnit})',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ));
    }
    if (_bestConsumptionValue != null) {
      items.add(ListTile(
        dense: true,
        leading: const Icon(Icons.eco, color: Colors.green),
        title: Text(AppLocalizations.of(context)!.bestconsumption),
        trailing: Text(
          '${_bestConsumptionValue!.toStringAsFixed(2)} ${units.consumptionUnit} (${_bestConsumptionDate ?? ''})',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ));
    }
    if (_daysSinceLastMaint != null) {
      items.add(ListTile(
        dense: true,
        leading: const Icon(Icons.build_circle, color: Colors.orange),
        title: Text( AppLocalizations.of(context)!.lastmaintenance),
        trailing: Text(AppLocalizations.of(context)!.daysago(_daysSinceLastMaint!), style: const TextStyle(fontWeight: FontWeight.bold)),
      ));
    }

    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(AppLocalizations.of(context)!.highlights, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue)).animate().shimmer(duration: 1000.ms, color: Colors.orange),
        const SizedBox(height: 8),
        Card(child: Column(children: items)),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildMaintenanceBreakdownCard() {
    final units = Provider.of<UnitsProvider>(context);
    if (_maintCount == 0) return const SizedBox.shrink();

    final topTypes = _maintSummaryByType.entries.toList()
      ..sort((a, b) => b.value.total.compareTo(a.value.total));
    final topCompanies = _maintSummaryByCompany.entries.toList()
      ..sort((a, b) => b.value.total.compareTo(a.value.total));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocalizations.of(context)!.maintenance,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.orange),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: _buildStatCard(AppLocalizations.of(context)!.maintstops, '$_maintCount', Icons.build, Colors.orange)),
            const SizedBox(width: 10),
            Expanded(child: _buildStatCard(AppLocalizations.of(context)!.avgservicecost, units.formatCurrency(_avgMaintCost), Icons.receipt_long, Colors.deepOrange)),
          ],
        ),
        const SizedBox(height: 10),
        Card(
          
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppLocalizations.of(context)!.bytype, style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blueGrey)),
                ...topTypes.map((e) => _buildListTile(
                      '${e.key} (${e.value.count}x)',
                      units.formatCurrency(e.value.total),
                    )),
                if (topCompanies.isNotEmpty) ...[
                  const Divider(),
                  Text(AppLocalizations.of(context)!.byworkshop, style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blueGrey)),
                  ...topCompanies.map((e) => _buildListTile(
                        '${e.key} (${e.value.count}x)',
                        units.formatCurrency(e.value.total),
                      )),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 30),
      ],
    );
  }

  Widget _buildChartsTab(BuildContext context) {
    final units = Provider.of<UnitsProvider>(context);
    final l10n = AppLocalizations.of(context)!;

    late final String title;
    late final List<FlSpot> spots;
    late final List<String> dates;
    late final Color color;
    late final String unit;

    switch (_selectedMetric) {
      case ChartMetric.pricePerLiter:
        title = l10n.chartpriceperliter;
        spots = _priceSpots;
        dates = _priceDates;
        color = Colors.green;
        unit = '${units.currencySymbol}/${units.volumeUnit}';
      case ChartMetric.consumption:
        title = l10n.chartconsumption;
        spots = _consumptionSpots;
        dates = _consumptionDates;
        color = Colors.blue;
        unit = units.consumptionUnit;
      case ChartMetric.costPerKm:
        title = l10n.costperkm;
        spots = _costPerKmSpots;
        dates = _costPerKmDates;
        color = Colors.purple;
        unit = '${units.currencySymbol}/${units.distanceUnit}';
    }
    final pieSlices = _getPieSlices(l10n);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: SegmentedButton<ChartMetric>(
              segments: [
                ButtonSegment(value: ChartMetric.pricePerLiter, label: Text('${units.currencySymbol}/${units.volumeUnit}')),
                ButtonSegment(value: ChartMetric.consumption, label: Text(units.consumptionUnit)),
                ButtonSegment(value: ChartMetric.costPerKm, label: Text('${units.currencySymbol}/${units.distanceUnit}')),
              ],
              selected: {_selectedMetric},
              onSelectionChanged: (selection) {
                HapticFeedback.lightImpact();
                setState(() => _selectedMetric = selection.first);
              },
            ),
          ),
          const SizedBox(height: 16),
          Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 10),
          _buildChartCard(spots, dates, color, unit),
          const SizedBox(height: 12),
          Center(
            child: SegmentedButton<PieMetric>(
              segments: [
                ButtonSegment(value: PieMetric.costSplit, label: Text(l10n.costs)),
                ButtonSegment(value: PieMetric.byCar, label: Text(l10n.cars)),
                ButtonSegment(value: PieMetric.maintenanceType, label: Text(l10n.mainttypes)),
                ButtonSegment(value: PieMetric.byStation, label: Text(l10n.stations)),
              ],
              selected: {_selectedPieMetric},
              onSelectionChanged: (selection) {
                setState(() {
                  _selectedPieMetric = selection.first;
                  _touchedPieIndex = -1;
                  _excludedPieLabels.clear();
                });
              },
            ),
          ),
          const SizedBox(height: 12),
          _buildPieChartCard(pieSlices),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
  
  Widget _buildCarFilterBar() {
    if (_allCars.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(AppLocalizations.of(context)!.filteractive),
              selected: _selectedCarFilter == -1,
              onSelected: (_) {
                _selectedCarFilter = -1;
                _touchedPieIndex = -1;
                _excludedPieLabels.clear();
                _recomputeFilteredStats();
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(AppLocalizations.of(context)!.filterall),
              selected: _selectedCarFilter == 0,
              onSelected: (_) {
                _selectedCarFilter = 0;
                _touchedPieIndex = -1;
                _excludedPieLabels.clear();
                _recomputeFilteredStats();
              },
            ),
          ),
          ..._allCars.map((car) {
            final int id = car['id'] as int;
            final String status = (car['status'] ?? 'Active').toString();
            final String label = status == 'Active'
                ? car['carName'].toString()
                : '${car['carName']} ($status)';
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(label),
                selected: _selectedCarFilter == id,
                onSelected: (_) {
                  _selectedCarFilter = id;
                  _touchedPieIndex = -1;
                  _excludedPieLabels.clear();
                  _recomputeFilteredStats();
                },
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildPeriodSpendList(List<Map<String, dynamic>> items, String periodKey) {
    final units = Provider.of<UnitsProvider>(context);
    if (items.isEmpty) {
      return Text(AppLocalizations.of(context)!.nodatayet, style: const TextStyle(color: Colors.grey));
    }

    return SizedBox(
      height: 130,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          final periodLabel = item[periodKey]?.toString() ?? 'Unknown';

          final fuel = (item['fuelSpend'] as num?)?.toDouble() ?? 0.0;
          final maint = (item['maintSpend'] as num?)?.toDouble() ?? 0.0;
          final carSpend = (item['carSpend'] as num?)?.toDouble() ?? 0.0;
          final carIncome = (item['carIncome'] as num?)?.toDouble() ?? 0.0;
          final total = (item['totalSpend'] as num?)?.toDouble() ?? 0.0;
          final dist = (item['distance'] as num?)?.toDouble() ?? 0.0;
          final lit = (item['liters'] as num?)?.toDouble() ?? 0.0;

          return SizedBox(
            width: 160,
            child: Card(
              
              
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () {
                  HapticFeedback.mediumImpact();
                  final double calcConsumption = dist > 0 ? (lit / dist) * 100 : 0.0;
                  final double calcPricePerLiter = lit > 0 ? (fuel / lit) : 0.0;
                  final double calcLitersPerEuro = fuel > 0 ? (lit / fuel) : 0.0;
                  final double calcCostPerKm = dist > 0 ? (total / dist) : 0.0;

                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    showDragHandle: true,
                    builder: (context) => StatisticsAvgCard(
                      selectedPeriod: periodLabel,
                      avgFuelSpend: fuel,
                      avgMaintSpend: maint,
                      avgCarSpend: carSpend,
                      avgCarIncome: carIncome,
                      totalAvgSpend: total,
                      avgDistance: dist,
                      avgLiters: lit,
                      avgConsumption: calcConsumption,
                      avgPricePerLiter: calcPricePerLiter,
                      avgLitersPerEuro: calcLitersPerEuro,
                      avgCostPerKm: calcCostPerKm,
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(periodLabel, style: const TextStyle(fontSize: 14, color: Colors.blueGrey, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Text('Fuel: ${units.formatCurrency(fuel)}', style: const TextStyle(fontSize: 13, color: Colors.blue)),
                      const SizedBox(height: 2),
                      Text('Maint: ${units.formatCurrency(maint)}', style: const TextStyle(fontSize: 13, color: Colors.orange)),
                      const Divider(height: 8),
                      Text('Total: ${units.formatCurrency(total)}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.teal)),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildChartCard(List<FlSpot> spots, List<String> bottomLabels, Color lineColor, String unit) {
  if (spots.isEmpty || spots.length < 2) {
    return Card(
      
      child: Padding(
        padding: EdgeInsets.all(32.0),
        child: Center(
          child: Text(
            AppLocalizations.of(context)!.notenoughdatatodrawchart,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
        ),
      ),
    );
  }
  // DYNAMIC INTERVAL: 
  // We divide the total spots by 5. 
  // This forces the chart to show a maximum of ~5 date labels evenly spaced,
  // whether you have 10 data points or 200!
  double labelInterval = spots.length > 20 ? (spots.length / 5).ceilToDouble() : 1.0;

  return Card(
    
    child: Padding(
      padding: const EdgeInsets.only(top: 16.0, right: 16.0, left: 16.0, bottom: 8.0),
      child: SizedBox(
        height: 200,
        child: LineChart(
          LineChartData(
            lineTouchData: LineTouchData(
              handleBuiltInTouches: true,
              touchTooltipData: LineTouchTooltipData(
                getTooltipColor: (_) => Colors.blueGrey.shade800,
                fitInsideHorizontally: true,
                fitInsideVertically: true,
                getTooltipItems: (touchedSpots) {
                  return touchedSpots.map((spot) {
                    final int idx = spot.x.toInt();
                    final String date = (idx >= 0 && idx < bottomLabels.length) ? bottomLabels[idx] : '';
                    return LineTooltipItem(
                      '$date\n${spot.y.toStringAsFixed(2)} $unit',
                      const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                    );
                  }).toList();
                },
              ),
            ),
            gridData: const FlGridData(show: false),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              // This is the new bottom axis logic:
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  interval: labelInterval,
                  reservedSize: 42, // Gives the text room to breathe 
                  getTitlesWidget: (value, meta) {
                    final int index = value.toInt();
                    // Grab the date string that matches the spot's X index 
                    if (index >= 0 && index < bottomLabels.length) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 8.0), // Adds the offset/space
                        child: Transform.rotate(
                          angle: -0.5, 
                          child: Text(
                            bottomLabels[index],
                            style: const TextStyle(fontSize: 10, color: Colors.grey),
                          ),
                        ),
                      );
                    }
                    return const Text('');
                  },
                ),
              ),
            ),
            borderData: FlBorderData(show: false),
            lineBarsData: [
              LineChartBarData(
                spots: spots,
                isCurved: false,
                color: lineColor,
                barWidth: 2,
                isStrokeCapRound: true,
                dotData: const FlDotData(show: false),
                belowBarData: BarAreaData(
                  show: true,
                  color: lineColor.withOpacity(0.2),
                ),
              ),
            ],
          ),
        ),
      ),
    )
    );
  }

  Widget _buildListTile(String title, String value) {
    
    return ListTile(
      title: Text(title, style: const TextStyle(fontSize: 14)),
      trailing: Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      visualDensity: VisualDensity.compact,
    );
  }
  Widget _buildMiniChart(String title, List<FlSpot> spots, List<String> bottomLabels, Color color, String unit) {
  if (spots.isEmpty || spots.length < 2) {
    return Card(
      
      child: Padding(
        padding: EdgeInsets.all(32.0),
        child: Center(
          child: Text(
            AppLocalizations.of(context)!.notenoughdatatodrawchart,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
        ),
      ),
    );
  }

  // DYNAMIC INTERVAL: 
  // We divide the total spots by 5. 
  // This forces the chart to show a maximum of ~5 date labels evenly spaced,
  // whether you have 10 data points or 200!
  double labelInterval = spots.length > 20 ? (spots.length / 5).ceilToDouble() : 1.0;

  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 20),
        SizedBox(
          height: 140, // Increased slightly from 120 to fit the dates
          child: LineChart(
            LineChartData(
              lineTouchData: LineTouchData(
                handleBuiltInTouches: true,
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (_) => Colors.blueGrey.shade800,
                  fitInsideHorizontally: true,
                  fitInsideVertically: true,
                  getTooltipItems: (touchedSpots) {
                    return touchedSpots.map((spot) {
                      final int idx = spot.x.toInt();
                      final String date = (idx >= 0 && idx < bottomLabels.length) ? bottomLabels[idx] : '';
                      return LineTooltipItem(
                        '$date\n${spot.y.toStringAsFixed(2)} $unit',
                        const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                      );
                    }).toList();
                  },
                ),
              ),
              gridData: const FlGridData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: true,reservedSize: 38)),
                
                // --- The New Bottom Axis ---
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 36, 
                    interval: labelInterval, // This is the magic property!
                    getTitlesWidget: (value, meta) {
                      final int index = value.toInt();
                      
                      if (index >= 0 && index < bottomLabels.length) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Transform.rotate(
                            angle: -0.5, // Slight angle to fit better
                            child: Text(
                              bottomLabels[index],
                              style: const TextStyle(fontSize: 9, color: Colors.grey),
                            ),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ),
              ), 
              borderData: FlBorderData(show: false),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: false,
                  color: color,
                  barWidth: 2,
                  isStrokeCapRound: true,
                  dotData: const FlDotData(show: false), // Set this to false if 200 dots look too messy
                  belowBarData: BarAreaData(show: true, color: color.withOpacity(0.2)),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
  
}
}