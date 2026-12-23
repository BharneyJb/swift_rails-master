import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import '../../home/views/home_view.dart';
import '../../search/views/search_view.dart';
import '../../tickets/views/my_tickets_view.dart';
import '../../profile/views/profile_view.dart';
import '../controllers/main_controller.dart';

class MainView extends GetView<MainController> {
  const MainView({super.key});

  // One Navigator key per tab so we can query/pop each tab's stack.
  static final List<GlobalKey<NavigatorState>> _navigatorKeys = [
    GlobalKey<NavigatorState>(), // Home
    GlobalKey<NavigatorState>(), // Search
    GlobalKey<NavigatorState>(), // Tickets
    GlobalKey<NavigatorState>(), // Profile
  ];

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      NavigatorPage(navigatorKey: _navigatorKeys[0], child: const HomeView()),
      NavigatorPage(navigatorKey: _navigatorKeys[1], child: const SearchView()),
      NavigatorPage(navigatorKey: _navigatorKeys[2], child: const MyTicketsView()),
      NavigatorPage(navigatorKey: _navigatorKeys[3], child: const ProfileView()),
    ];

    return PopScope(
      // Never let the system handle the back press automatically.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;

        final int index = controller.currentIndex.value;
        final NavigatorState? tabNav = _navigatorKeys[index].currentState;

        // 1. If the current tab has inner routes, pop them first.
        if (tabNav != null && tabNav.canPop()) {
          tabNav.pop();
          return;
        }

        // 2. Not on the Home tab → go to Home.
        if (index != 0) {
          controller.changePage(0);
          return;
        }

        // 3. Already on Home → double-tap to exit.
        final bool shouldExit = await controller.onHomeBackPress();
        if (shouldExit) {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        body: Obx(() => IndexedStack(
          index: controller.currentIndex.value,
          children: pages,
        )),
        bottomNavigationBar: Obx(() => NavigationBar(
              selectedIndex: controller.currentIndex.value,
              onDestinationSelected: (index) {
                // Tapping the open tab again goes back to its first screen
                if (index == controller.currentIndex.value) {
                  _navigatorKeys[index]
                      .currentState
                      ?.popUntil((route) => route.isFirst);
                }
                controller.changePage(index);
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Iconsax.home),
                  selectedIcon: Icon(Iconsax.home_15),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Icon(Iconsax.search_normal),
                  selectedIcon: Icon(Iconsax.search_normal_1),
                  label: 'Search',
                ),
                NavigationDestination(
                  icon: Icon(Iconsax.ticket),
                  label: 'Tickets',
                ),
                NavigationDestination(
                  icon: Icon(Iconsax.user),
                  selectedIcon: Icon(Iconsax.profile_circle5),
                  label: 'Profile',
                ),
              ],
            )),
      ),
    );
  }
}

class NavigatorPage extends StatelessWidget {
  final Widget child;
  final GlobalKey<NavigatorState> navigatorKey;

  const NavigatorPage({
    super.key,
    required this.navigatorKey,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Navigator(
      key: navigatorKey,
      onGenerateRoute: (settings) {
        return MaterialPageRoute(
          builder: (_) => child,
          settings: settings,
        );
      },
    );
  }
}
