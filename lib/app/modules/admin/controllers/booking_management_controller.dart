import 'package:get/get.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/api_endpoints.dart';

class BookingManagementController extends GetxController {
  final ApiService _apiService = Get.find();

  final RxList<dynamic> bookings = <dynamic>[].obs;
  final RxBool isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    fetchBookings();
  }

  Future<void> fetchBookings() async {
    try {
      isLoading.value = true;
      final response = await _apiService.get(ApiEndpoints.adminBookings);
      final List data = response.data;
      bookings.assignAll(data);
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch bookings: ${e.toString()}',
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      isLoading.value = false;
    }
  }

  /// Sends a cancelled booking's money back through Paystack.
  Future<bool> refundBooking(int id) async {
    try {
      isLoading.value = true;
      await _apiService.post(ApiEndpoints.adminRefundBooking(id));
      await fetchBookings();
      return true;
    } catch (e) {
      Get.snackbar('Error', 'Failed to send the refund: ${e.toString()}',
          snackPosition: SnackPosition.BOTTOM);
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> cancelBooking(int id) async {
    try {
      isLoading.value = true;
      await _apiService.post(ApiEndpoints.adminCancelBooking(id));
      await fetchBookings();
      return true;
    } catch (e) {
      Get.snackbar('Error', 'Failed to cancel booking: ${e.toString()}',
          snackPosition: SnackPosition.BOTTOM);
      return false;
    } finally {
      isLoading.value = false;
    }
  }
}
