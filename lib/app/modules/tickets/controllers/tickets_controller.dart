import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/payment_service.dart';
import '../../../core/utils/api_endpoints.dart';
import '../../../routes/app_routes.dart';

class TicketsController extends GetxController {
  final ApiService _apiService = Get.find();

  final RxList tickets = [].obs;
  final RxBool isLoading = false.obs;
  final RxBool hasError = false.obs;
  final RxBool isPaying = false.obs;

  @override
  void onInit() {
    super.onInit();
    fetchTickets();
  }

  Future<void> fetchTickets() async {
    try {
      isLoading.value = true;
      hasError.value = false;
      final response = await _apiService.get(ApiEndpoints.bookings);

      if (response.statusCode == 200) {
        // API may return a bare array or {bookings: [...]}
        final dynamic raw = response.data;
        if (raw is List) {
          tickets.value = raw;
        } else if (raw is Map) {
          tickets.value = raw['bookings'] ?? raw['data'] ?? [];
        } else {
          tickets.value = [];
        }
      }
    } catch (e) {
      debugPrint('Error fetching tickets: $e');
      hasError.value = true;
      // Keep empty list on error (e.g. 404 = no bookings yet)
      tickets.value = [];
    } finally {
      isLoading.value = false;
    }
  }

  /// Starts or retries payment for a booking that isn't paid yet
  Future<void> completePayment(int bookingId) async {
    if (isPaying.value) return;
    try {
      isPaying.value = true;
      final result = await Get.find<PaymentService>().pay(bookingId);
      if (result.isPaid) {
        Get.offAllNamed(AppRoutes.PAYMENT_SUCCESS, arguments: bookingId);
        return;
      }
      Get.snackbar('Payment not completed', result.message,
          snackPosition: SnackPosition.BOTTOM);
    } catch (e) {
      Get.snackbar('Payment failed', e.toString(),
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      isPaying.value = false;
    }
    await fetchTickets();
  }
}
