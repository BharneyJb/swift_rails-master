import 'package:get/get.dart';
import '../../tickets/controllers/tickets_controller.dart';
import '../controllers/notifications_controller.dart';

class NotificationsBinding extends Bindings {
  @override
  void dependencies() {
    // Already there when opened from the main screen, but not from anywhere else
    if (!Get.isRegistered<TicketsController>()) {
      Get.lazyPut<TicketsController>(() => TicketsController());
    }
    Get.lazyPut<NotificationsController>(() => NotificationsController());
  }
}
