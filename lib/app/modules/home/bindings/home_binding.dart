import 'package:get/get.dart';
import '../../search/controllers/search_controller.dart';
import '../../tickets/controllers/tickets_controller.dart';
import '../controllers/home_controller.dart';

class HomeBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<HomeController>(() => HomeController());
    // The home screen has the search form and the passenger's next trip on it
    Get.lazyPut<TrainSearchController>(() => TrainSearchController());
    Get.lazyPut<TicketsController>(() => TicketsController());
  }
}
