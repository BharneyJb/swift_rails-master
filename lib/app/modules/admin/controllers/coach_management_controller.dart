import 'package:get/get.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/api_endpoints.dart';
import '../../../data/models/train_model.dart';
import '../../../data/models/travel_class_model.dart';
import '../../../widgets/app_snack.dart';

/// Coaches and the seats in them.
class CoachManagementController extends GetxController {
  final ApiService _apiService = Get.find();

  final RxList<Map<String, dynamic>> coaches = <Map<String, dynamic>>[].obs;
  final RxList<TrainModel> trains = <TrainModel>[].obs;
  final RxList<TravelClassModel> classes = <TravelClassModel>[].obs;

  /// The seats of the coach that is open.
  final RxList<Map<String, dynamic>> seats = <Map<String, dynamic>>[].obs;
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
        _apiService.get(ApiEndpoints.adminCoaches),
        _apiService.get(ApiEndpoints.adminTrains),
        _apiService.get(ApiEndpoints.adminTravelClasses),
      ]);
      coaches.assignAll(
          (results[0].data as List).map((e) => Map<String, dynamic>.from(e)));
      trains.assignAll(
          (results[1].data as List).map((e) => TrainModel.fromJson(e)));
      classes.assignAll((results[2].data as List).map((e) =>
          TravelClassModel.fromJson(
              {'travelClassId': e['id'], 'travelClass': e['name']})));
    } catch (e) {
      AppSnack.error('Could not load coaches', e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> create({
    required String code,
    required int trainId,
    required int travelClassId,
    required int seatCount,
  }) async {
    try {
      isSaving.value = true;
      await _apiService.post(ApiEndpoints.adminCoaches, data: {
        'code': code,
        'trainId': trainId,
        'travelClassId': travelClassId,
        'seatCount': seatCount,
      });
      await load();
      return true;
    } catch (e) {
      AppSnack.error('Could not add the coach', e.toString());
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> delete(int id) async {
    try {
      await _apiService.delete(ApiEndpoints.adminCoachDetails(id));
      await load();
    } catch (e) {
      AppSnack.error('Could not delete the coach', e.toString());
    }
  }

  Future<void> loadSeats(int coachId) async {
    seats.clear();
    try {
      final response =
          await _apiService.get(ApiEndpoints.adminCoachSeats(coachId));
      seats.assignAll(
          (response.data as List).map((e) => Map<String, dynamic>.from(e)));
    } catch (e) {
      AppSnack.error('Could not load the seats', e.toString());
    }
  }

  /// Takes a broken seat off sale, or puts it back.
  Future<void> toggleSeat(int coachId, Map<String, dynamic> seat) async {
    final next = seat['status'] == 'Unavailable' ? 'Available' : 'Unavailable';
    try {
      await _apiService.put(ApiEndpoints.adminSeatStatus(seat['id'] as int),
          data: {'status': next});
      await loadSeats(coachId);
    } catch (e) {
      AppSnack.error('Could not change the seat', e.toString());
    }
  }
}
