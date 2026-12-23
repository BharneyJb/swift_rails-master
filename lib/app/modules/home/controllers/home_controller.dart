import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/utils/api_endpoints.dart';
import '../../../data/models/schedule_model.dart';
import '../../../data/models/user_model.dart';
import '../../tickets/controllers/tickets_controller.dart';

class HomeController extends GetxController {
  final ApiService _apiService = Get.find();
  final StorageService _storageService = Get.find();

  final Rx<UserModel?> currentUser = Rx<UserModel?>(null);
  final RxList<ScheduleModel> upcomingSchedules = <ScheduleModel>[].obs;
  final RxList<RouteSummary> routes = <RouteSummary>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool hasError = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadUserData();
    fetchUpcomingSchedules();
    fetchRoutes();
  }

  void loadUserData() {
    final userData = _storageService.userData;
    if (userData != null) {
      currentUser.value = UserModel.fromJson(userData);
    }
  }

  /// Called by ProfileController after a successful profile update so the
  /// home screen name/avatar updates without a full page reload.
  void refreshUser() => loadUserData();

  Future<void> fetchUpcomingSchedules() async {
    try {
      isLoading.value = true;
      hasError.value = false;
      // Trains that haven't left yet and still have a free seat
      final response = await _apiService.get(ApiEndpoints.schedulesUpcoming);

      if (response.statusCode == 200) {
        final List<dynamic> data = response.data is List
            ? response.data as List<dynamic>
            : [];
        upcomingSchedules.value = data
            .map((e) => ScheduleModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      debugPrint('Error fetching upcoming schedules: $e');
      hasError.value = true;
    } finally {
      isLoading.value = false;
    }
  }

  /// Every route with a train still to come, busiest first.
  Future<void> fetchRoutes() async {
    try {
      final response = await _apiService.get('${ApiEndpoints.schedules}/popular');

      if (response.statusCode == 200) {
        final dynamic raw = response.data;
        final List<dynamic> data = raw is List
            ? raw
            : (raw is Map ? (raw['routes'] ?? raw['schedules'] ?? raw['data'] ?? []) : []);
        routes.value = RouteSummary.summarise(data
            .map((e) => ScheduleModel.fromJson(e as Map<String, dynamic>)));
      }
    } catch (e) {
      debugPrint('Error fetching popular routes: $e');
    }
  }

  Future<void> refreshData() async {
    await Future.wait([
      fetchUpcomingSchedules(),
      fetchRoutes(),
      Get.find<TicketsController>().fetchTickets(),
    ]);
  }
}

/// All the trains between two stations, as one entry.
class RouteSummary {
  final String from;
  final String to;
  final int trains;
  final DateTime nextDeparture;

  const RouteSummary(this.from, this.to, this.trains, this.nextDeparture);

  static List<RouteSummary> summarise(Iterable<ScheduleModel> schedules) {
    final byRoute = <(String, String), List<ScheduleModel>>{};
    for (final s in schedules.where((s) => !s.hasDeparted)) {
      byRoute.putIfAbsent((s.from, s.to), () => []).add(s);
    }
    return byRoute.entries.map((e) {
      final next = e.value
          .map((s) => s.departureTime)
          .reduce((a, b) => a.isBefore(b) ? a : b);
      return RouteSummary(e.key.$1, e.key.$2, e.value.length, next);
    }).toList()
      ..sort((a, b) => b.trains.compareTo(a.trains));
  }
}
