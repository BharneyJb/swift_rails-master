import 'package:get/get.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/utils/api_endpoints.dart';
import '../../../routes/app_routes.dart';

class AdminController extends GetxController {
  final ApiService _apiService = Get.find();
  final StorageService _storageService = Get.find();

  final RxInt totalTrains = 0.obs;
  final RxInt totalStations = 0.obs;
  final RxInt totalBookings = 0.obs;
  final RxInt activeRoutes = 0.obs;
  final RxBool isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    fetchDashboardSummaries();
  }

  Future<void> logout() async {
    await _storageService.clearSession();
    Get.offAllNamed(AppRoutes.LOGIN);
  }

  Future<void> fetchDashboardSummaries() async {
    try {
      isLoading.value = true;

      // Perform parallel calls for efficiency
      final results = await Future.wait([
        _apiService.get(ApiEndpoints.adminTrains),
        _apiService.get(ApiEndpoints.adminStations),
        _apiService.get(ApiEndpoints.adminBookings),
        _apiService.get(ApiEndpoints.adminSchedules),
      ]);

      final trainsData = results[0].data as List;
      final stationsData = results[1].data as List;
      final bookingsData = results[2].data as List;

      totalTrains.value = trainsData.length;
      totalStations.value = stationsData.length;
      totalBookings.value = bookingsData.length;
      // A route is a pair of stations with a train still to run between them
      final now = DateTime.now();
      activeRoutes.value = {
        for (final trip in results[3].data as List)
          if (DateTime.tryParse('${trip['departureTime']}')?.isAfter(now) ??
              false)
            '${trip['from']}>${trip['to']}',
      }.length;
    } catch (e) {
      Get.snackbar('Error', 'Failed to load dashboard summaries: ${e.toString()}',
        snackPosition: SnackPosition.BOTTOM);
    } finally {
      isLoading.value = false;
    }
  }
}
