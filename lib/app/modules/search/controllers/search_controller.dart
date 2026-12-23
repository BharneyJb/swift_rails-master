import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/utils/api_endpoints.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/schedule_model.dart';
import '../../../data/models/station_model.dart';
import '../../../data/models/travel_class_model.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/app_snack.dart';
import '../../main/controllers/main_controller.dart';

enum TrainSort { earliest, fastest }

class TrainSearchController extends GetxController {
  final ApiService _apiService = Get.find();
  final StorageService _storageService = Get.find();

  static const _maxRecent = 4;

  /// How many days ahead a date can be picked.
  static const daysAhead = 90;

  final RxList<StationModel> stations = <StationModel>[].obs;
  final Rx<StationModel?> fromStation = Rx<StationModel?>(null);
  final Rx<StationModel?> toStation = Rx<StationModel?>(null);
  final Rx<DateTime> selectedDate = DateTime.now().obs;
  final RxList<ScheduleModel> searchResults = <ScheduleModel>[].obs;
  final Rx<TrainSort> sort = TrainSort.earliest.obs;
  final RxBool isSearching = false.obs;
  final RxBool isLoading = false.obs;
  final RxBool stationsFailed = false.obs;
  final RxBool hasSearched = false.obs;
  final RxBool hasError = false.obs;

  /// Station pairs searched before, newest first.
  final RxList<Map<String, dynamic>> recentSearches =
      <Map<String, dynamic>>[].obs;

  /// Cheapest adult fare. Fares depend on the class, not on the train.
  final Rxn<double> lowestFare = Rxn<double>();

  int _latestSearch = 0;

  @override
  void onInit() {
    super.onInit();
    recentSearches.assignAll(_storageService.recentSearches);
    fetchStations();
    _fetchLowestFare();
  }

  Future<void> fetchStations() async {
    try {
      isLoading.value = true;
      stationsFailed.value = false;
      final response = await _apiService.get(ApiEndpoints.stations);

      if (response.statusCode == 200) {
        // API may return a bare array or {stations: [...]}
        final dynamic raw = response.data;
        final List<dynamic> data = raw is List
            ? raw
            : (raw is Map ? (raw['stations'] ?? raw['data'] ?? []) : []);
        stations.value = data
            .map((e) => StationModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      debugPrint('Error fetching stations: $e');
      stationsFailed.value = true;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _fetchLowestFare() async {
    try {
      final response = await _apiService.get(ApiEndpoints.faresPricing);
      final fares = (response.data as List)
          .map((e) => TravelClassModel.fromJson(e).adultAmount)
          .where((amount) => amount > 0);
      if (fares.isNotEmpty) {
        lowestFare.value = fares.reduce((a, b) => a < b ? a : b);
      }
    } catch (e) {
      debugPrint('Error fetching fares: $e'); // cards just leave the price out
    }
  }

  /// Results without trains that have already left, in the chosen order.
  List<ScheduleModel> get visibleResults {
    final trains = searchResults.where((s) => !s.hasDeparted).toList();
    Duration length(ScheduleModel s) =>
        s.arrivalTime.difference(s.departureTime);
    trains.sort((a, b) => sort.value == TrainSort.fastest
        ? length(a).compareTo(length(b))
        : a.departureTime.compareTo(b.departureTime));
    return trains;
  }

  Future<void> searchTrains() async {
    final from = fromStation.value;
    final to = toStation.value;
    if (from == null || to == null) {
      AppSnack.error('Choose your stations',
          'Pick where you are leaving from and where you are going.');
      return;
    }

    // Changing the date quickly can start a search before the last one is back
    final search = ++_latestSearch;
    try {
      isSearching.value = true;
      hasError.value = false;
      _remember(from, to);
      final response = await _apiService.get(
        ApiEndpoints.schedulesByRoute(from.id, to.id),
        queryParameters: {
          'date': selectedDate.value.toIso8601String(),
        },
      );
      if (search != _latestSearch) return;

      if (response.statusCode == 200) {
        final dynamic raw = response.data;
        final List<dynamic> data = raw is List
            ? raw
            : (raw is Map ? (raw['schedules'] ?? raw['data'] ?? []) : []);
        searchResults.value = data
            .map((e) => ScheduleModel.fromJson(e as Map<String, dynamic>))
            .toList();
        hasSearched.value = true;
        // The app may have opened offline
        if (lowestFare.value == null) unawaited(_fetchLowestFare());
      }
    } catch (e) {
      debugPrint('Error searching trains: $e');
      if (search != _latestSearch) return;
      searchResults.clear();
      hasError.value = true;
    } finally {
      if (search == _latestSearch) isSearching.value = false;
    }
  }

  void selectStation(StationModel station, {required bool isFrom}) {
    final chosen = isFrom ? fromStation : toStation;
    final other = isFrom ? toStation : fromStation;
    // Picking the other end's station means the trip goes the other way
    if (other.value?.id == station.id) other.value = chosen.value;
    chosen.value = station;
    _clearResults();
  }

  void swapStations() {
    final temp = fromStation.value;
    fromStation.value = toStation.value;
    toStation.value = temp;
    _clearResults();
  }

  /// Changes the date. If results are showing, they are searched for again.
  void selectDate(DateTime date) {
    selectedDate.value = date;
    if (hasSearched.value || hasError.value) searchTrains();
  }

  bool get canSearchNextDay => selectedDate.value
      .isBefore(DateTime.now().add(const Duration(days: daysAhead - 1)));

  void searchNextDay() {
    final day = selectedDate.value;
    selectDate(DateTime(day.year, day.month, day.day + 1));
  }

  void _clearResults() {
    _latestSearch++;
    isSearching.value = false;
    hasSearched.value = false;
    hasError.value = false;
    searchResults.clear();
  }

  void _remember(StationModel from, StationModel to) {
    recentSearches.removeWhere(
        (s) => s['fromName'] == from.name && s['toName'] == to.name);
    recentSearches.insert(0, {'fromName': from.name, 'toName': to.name});
    if (recentSearches.length > _maxRecent) {
      recentSearches.removeRange(_maxRecent, recentSearches.length);
    }
    _storageService.saveRecentSearches(recentSearches.toList());
  }

  void clearRecentSearches() {
    recentSearches.clear();
    _storageService.saveRecentSearches([]);
  }

  Future<void> searchByCriteria({
    required String fromName,
    required String toName,
    required DateTime date,
  }) async {
    if (stations.isEmpty) await fetchStations();
    final from = _findStationByName(fromName);
    final to = _findStationByName(toName);

    if (from == null || to == null) {
      AppSnack.error('Route not found',
          'We couldn\'t load that route. Please choose the stations yourself.');
      return;
    }

    fromStation.value = from;
    toStation.value = to;
    selectedDate.value = date;

    await searchTrains();
  }

  /// Opens the Search tab with this route filled in and searched for.
  static void openRoute(String from, String to, {DateTime? date}) {
    Get.until((route) => route.settings.name == AppRoutes.MAIN || route.isFirst);
    if (Get.isRegistered<MainController>()) {
      Get.find<MainController>().changePage(MainController.searchTab);
    }
    final today = DateTime.now();
    Get.find<TrainSearchController>().searchByCriteria(
      fromName: from,
      toName: to,
      // Midnight of another day is fine, but today keeps the time
      date: date == null || Fmt.isSameDay(date, today) ? today : date,
    );
  }

  StationModel? _findStationByName(String name) {
    return stations.firstWhereOrNull(
      (s) => s.name.toLowerCase().trim() == name.toLowerCase().trim(),
    );
  }
}
