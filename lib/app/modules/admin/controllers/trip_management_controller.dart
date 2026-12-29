import 'package:get/get.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/api_endpoints.dart';
import '../../../data/models/station_model.dart';
import '../../../data/models/train_model.dart';
import '../../../widgets/app_snack.dart';

/// The timetable: each trip is one train going from one station to another.
class TripManagementController extends GetxController {
  final ApiService _apiService = Get.find();

  final RxList<Map<String, dynamic>> trips = <Map<String, dynamic>>[].obs;
  final RxList<TrainModel> trains = <TrainModel>[].obs;
  final RxList<StationModel> stations = <StationModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isSaving = false.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    try {
      isLoading.value = true;
      final results = await Future.wait([
        _apiService.get(ApiEndpoints.adminSchedules),
        _apiService.get(ApiEndpoints.adminTrains),
        _apiService.get(ApiEndpoints.adminStations),
      ]);
      trips.assignAll(
          (results[0].data as List).map((e) => Map<String, dynamic>.from(e)));
      trains.assignAll(
          (results[1].data as List).map((e) => TrainModel.fromJson(e)));
      stations.assignAll(
          (results[2].data as List).map((e) => StationModel.fromJson(e)));
    } catch (e) {
      AppSnack.error('Could not load the timetable', e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> create({
    required String name,
    required int trainId,
    required int from,
    required int to,
    required DateTime departure,
    required DateTime arrival,
  }) async {
    try {
      isSaving.value = true;
      await _apiService.post(ApiEndpoints.adminSchedules, data: {
        'name': name,
        'trainId': trainId,
        'departureStation': from,
        'stationId': to,
        // Sent in UTC so the server reads the same moment whatever its zone
        'departureTime': departure.toUtc().toIso8601String(),
        'arrivalTime': arrival.toUtc().toIso8601String(),
      });
      await load();
      return true;
    } catch (e) {
      AppSnack.error('Could not add the trip', e.toString());
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> delete(int id) async {
    try {
      await _apiService.delete(ApiEndpoints.adminScheduleDetails(id));
      await load();
    } catch (e) {
      AppSnack.error('Could not delete the trip', e.toString());
    }
  }
}
