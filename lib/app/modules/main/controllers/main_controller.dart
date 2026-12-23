import 'package:get/get.dart';
import '../../../widgets/app_snack.dart';

class MainController extends GetxController {
  static const homeTab = 0;
  static const searchTab = 1;
  static const ticketsTab = 2;
  static const profileTab = 3;

  final RxInt currentIndex = homeTab.obs;

  DateTime? _lastBackPressTime;

  /// Pass a tab number as the route argument to open on that tab.
  @override
  void onInit() {
    super.onInit();
    final tab = Get.arguments;
    if (tab is int && tab >= homeTab && tab <= profileTab) {
      currentIndex.value = tab;
    }
  }

  void changePage(int index) {
    currentIndex.value = index;
  }

  /// Returns true when the app should exit (second back-press within 2 s).
  Future<bool> onHomeBackPress() async {
    final now = DateTime.now();
    if (_lastBackPressTime == null ||
        now.difference(_lastBackPressTime!) > const Duration(seconds: 2)) {
      _lastBackPressTime = now;
      AppSnack.info('Leaving Swift Rails?', 'Press back again to exit');
      return false;
    }
    return true;
  }
}
