import 'package:get/get.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/api_endpoints.dart';

/// Checks a passenger's ticket at the gate. The server decides: it knows whether
/// the code is genuine, paid for, and not used already.
class TicketScannerController extends GetxController {
  final ApiService _apiService = Get.find();

  final RxBool isChecking = false.obs;

  /// The passenger who was just let through, or null.
  final Rxn<Map<String, dynamic>> passenger = Rxn<Map<String, dynamic>>();

  /// Why the last ticket was turned away, or empty.
  final RxString refusal = ''.obs;

  /// The camera reports the same code many times, so a result stays up until
  /// [reset] is called.
  bool get isBusy =>
      isChecking.value || passenger.value != null || refusal.isNotEmpty;

  Future<void> check(String code) async {
    if (code.trim().isEmpty || isBusy) return;
    try {
      isChecking.value = true;
      final response = await _apiService
          .post(ApiEndpoints.adminBoardTicket, data: {'code': code.trim()});
      passenger.value = Map<String, dynamic>.from(response.data);
    } catch (e) {
      refusal.value = e.toString();
    } finally {
      isChecking.value = false;
    }
  }

  void reset() {
    passenger.value = null;
    refusal.value = '';
  }
}
