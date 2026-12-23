import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:swyft_rails/app/config/theme/app_theme.dart';
import 'package:swyft_rails/app/data/models/schedule_model.dart';
import 'package:swyft_rails/app/data/models/trip.dart';
import 'package:swyft_rails/app/modules/home/controllers/home_controller.dart';
import 'package:swyft_rails/app/modules/main/controllers/main_controller.dart';
import 'package:swyft_rails/app/modules/search/controllers/search_controller.dart';
import 'package:swyft_rails/app/modules/tickets/controllers/tickets_controller.dart';
import 'package:swyft_rails/app/routes/app_pages.dart';
import 'package:swyft_rails/app/routes/app_routes.dart';
import 'package:swyft_rails/app/widgets/schedule_card.dart';

import 'support/fake_app.dart';

String inHours(num hours) => DateTime.now()
    .add(Duration(minutes: (hours * 60).round()))
    .toUtc()
    .toIso8601String();

/// The shape GET /schedules/route/:from/:to really has: names in fromStation
/// and toStation, a number in departureStation, and no price or seat count.
Map<String, dynamic> routeTrain(int id, num leaves, num arrives) => {
      'id': id,
      'name': 'Lagos Ibadan $id',
      'trainName': 'LI-$id',
      'departureStation': '1',
      'stationId': 3,
      'fromStation': 'Mobolaji Johnson',
      'toStation': 'Moniya',
      'departureTime': inHours(leaves),
      'arrivalTime': inHours(arrives),
    };

Map<String, dynamic> booking(int id, String status, num leaves,
        {num? heldFor, String paymentStatus = 'unpaid'}) =>
    {
      'id': id,
      'status': status,
      'paymentStatus': paymentStatus,
      'fromStation': 'Mobolaji Johnson',
      'toStation': 'Moniya',
      'departureTime': inHours(leaves),
      'arrivalTime': inHours(leaves + 2.5),
      'holdExpiresAt': heldFor == null ? null : inHours(heldFor),
      'seats': 'A12',
      'totalAmount': 3600,
    };

void main() {
  setUpAll(initStorage);

  setUp(() async {
    await startServices();
    await storage.setFirstTime(false);
    await storage.setLoggedIn(true);
    await storage.saveUserData({
      'id': 1,
      'firstName': 'Ada',
      'surname': 'Obi',
      'email': 'ada@example.com',
      'phone': '08031234567',
      'nin': '12345678901',
    });
    server.replies.addAll({
      'GET /stations': [
        {
          'id': 1,
          'stationCode': 'LMS',
          'name': 'Mobolaji Johnson',
          'city': 'Lagos'
        },
        {'id': 3, 'stationCode': 'IBD', 'name': 'Moniya', 'city': 'Ibadan'},
        {'id': 4, 'stationCode': 'IDU', 'name': 'Idu', 'city': 'Abuja'},
      ],
      'GET /fares/pricing': [
        {
          'travelClassId': 1,
          'travelClass': 'Standard',
          'adultAmount': 3600,
          'childAmount': 3000
        },
        {
          'travelClassId': 2,
          'travelClass': 'Business',
          'adultAmount': 6500,
          'childAmount': 5000
        },
      ],
      'GET /schedules/upcoming': [
        {
          'id': 1,
          'trainName': 'Lagos Ibadan Morning',
          'from': 'Mobolaji Johnson',
          'to': 'Moniya',
          'departureTime': inHours(3),
          'arrivalTime': inHours(5.5),
          'available_seats': 76,
        }
      ],
      'GET /schedules/popular': [
        {
          'id': 9,
          'from': 'Idu',
          'to': 'Moniya',
          'departureTime': inHours(-30),
          'arrivalTime': inHours(-28)
        },
        {
          'id': 1,
          'from': 'Mobolaji Johnson',
          'to': 'Moniya',
          'departureTime': inHours(3),
          'arrivalTime': inHours(5)
        },
        {
          'id': 2,
          'from': 'Mobolaji Johnson',
          'to': 'Moniya',
          'departureTime': inHours(9),
          'arrivalTime': inHours(11)
        },
      ],
      'GET /schedules/route/1/3': {
        'schedules': [
          routeTrain(201, 3, 6),
          routeTrain(305, 5, 7),
          routeTrain(101, -1, 1),
        ]
      },
      'GET /schedules/1/options': {
        'coaches': [
          {
            'id': 1,
            'code': 'A',
            'seats': [
              for (var i = 1; i <= 8; i++)
                {
                  'id': i,
                  'code': 'A-$i',
                  'coachId': 1,
                  'status': i == 1 ? 'Unavailable' : 'Available'
                },
            ],
          }
        ]
      },
      'GET /bookings': [],
      'GET /customers': storage.userData!,
      'POST /bookings': {'bookingId': 77},
      'POST /payments/initialize': {'accessCode': 'code', 'reference': 'ref'},
      'GET /payments/verify/ref': {'status': 'Paid'},
    });
  });
  tearDown(Get.reset);

  /// Opens the app on a small phone, where text is most likely not to fit.
  Future<void> openApp(WidgetTester tester,
      {String route = AppRoutes.MAIN,
      Size size = const Size(360, 720),
      ThemeMode mode = ThemeMode.light,
      double textScale = 1}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(GetMaterialApp(
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: mode,
      initialRoute: route,
      getPages: AppPages.pages,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> tapOn(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Lets a snackbar finish, so no timer outlives the test.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
  }

  group('schedules', () {
    test('a route search gives station names, not numbers', () {
      final train = ScheduleModel.fromJson(routeTrain(1, 3, 5));
      expect(train.from, 'Mobolaji Johnson');
      expect(train.to, 'Moniya');
      expect(train.availableSeats, isNull);
    });

    test('times are in the phone\'s time zone', () {
      final train =
          ScheduleModel.fromJson({'departureTime': '2030-01-01T09:00:00.000Z'});
      expect(train.departureTime.isUtc, isFalse);
      expect(train.departureTime.toUtc().hour, 9);
    });

    test('routes leave out trains that have gone', () {
      final routes = RouteSummary.summarise(
          (server.replies['GET /schedules/popular'] as List)
              .map((e) => ScheduleModel.fromJson(e)));
      expect(routes, hasLength(1));
      expect(routes.single.trains, 2);
    });
  });

  group('trips', () {
    test('are sorted into upcoming and past', () {
      Trip trip(String status, num leaves) => Trip(booking(1, status, leaves));
      expect(trip('Paid', 5).isUpcoming, isTrue);
      expect(trip('Pending', 5).isUpcoming, isTrue);
      expect(trip('Paid', -5).isCompleted, isTrue);
      expect(trip('Cancelled', 5).isUpcoming, isFalse);
      expect(trip('Cancelled', -5).isCompleted, isFalse);
    });

    test('a train that has left can\'t be paid for', () {
      expect(Trip(booking(1, 'Expired', 5)).canPay, isTrue);
      expect(Trip(booking(1, 'Expired', -5)).canPay, isFalse);
    });
  });

  group('searching', () {
    testWidgets('shows trains still to leave, and remembers the route',
        (tester) async {
      await openApp(tester);
      Get.find<MainController>().changePage(MainController.searchTab);
      final search = Get.find<TrainSearchController>();
      search.selectStation(search.stations[0], isFrom: true);
      search.selectStation(search.stations[1], isFrom: false);
      await search.searchTrains();
      await tester.pumpAndSettle();

      expect(find.text('2 trains · Today'), findsOneWidget);
      expect(find.text('LI-101'), findsNothing);
      expect(search.visibleResults.first.trainName, 'LI-201');
      await tapOn(tester, find.text('Fastest').first);
      expect(search.visibleResults.first.trainName, 'LI-305');

      expect(storage.recentSearches.single,
          {'fromName': 'Mobolaji Johnson', 'toName': 'Moniya'});
      await storage.clearSession();
      expect(storage.recentSearches, isEmpty);
    });

    testWidgets('a failed search never shows made-up trains', (tester) async {
      server.replies.remove('GET /schedules/route/1/3');
      await openApp(tester, route: AppRoutes.SEARCH);
      final search = Get.find<TrainSearchController>();
      await search.searchByCriteria(
          fromName: 'Mobolaji Johnson', toName: 'Moniya', date: DateTime.now());
      await tester.pumpAndSettle();
      expect(search.searchResults, isEmpty);
      expect(find.byType(ScheduleCard), findsNothing);
      expect(find.text("Couldn't connect to SwyftRails"), findsOneWidget);
    });

    testWidgets('the form makes way for the trains and can be brought back',
        (tester) async {
      await openApp(tester, route: AppRoutes.SEARCH);
      final search = Get.find<TrainSearchController>();
      expect(find.text('Where to?'), findsOneWidget);
      search.selectStation(search.stations[0], isFrom: true);
      search.selectStation(search.stations[1], isFrom: false);
      await tapOn(tester, find.text('Search trains'));
      expect(find.text('Search trains'), findsNothing);
      expect(find.text('Moniya, Ibadan'), findsOneWidget);

      final now = DateTime.now();
      final tomorrow = DateTime(now.year, now.month, now.day + 1);
      await tapOn(tester, find.text('${tomorrow.day}'));
      expect(search.selectedDate.value, tomorrow);
      expect(
          server.calls.where((c) => c.contains('/route/1/3')), hasLength(2));

      await tapOn(tester, find.byTooltip('Edit search'));
      expect(find.text('Search trains'), findsOneWidget);
    });

    testWidgets('stations can be found by city', (tester) async {
      await openApp(tester, route: AppRoutes.SEARCH);
      await tapOn(tester, find.text('Choose a station').first);
      await tester.enterText(find.byType(TextField), 'abu');
      await tester.pumpAndSettle();
      expect(find.text('Moniya'), findsNothing);
      await tapOn(tester, find.text('Idu'));
      expect(Get.find<TrainSearchController>().fromStation.value?.name, 'Idu');
    });

    testWidgets('both ends can\'t be the same station', (tester) async {
      await openApp(tester, route: AppRoutes.SEARCH);
      final search = Get.find<TrainSearchController>();
      search.selectStation(search.stations[0], isFrom: true);
      search.selectStation(search.stations[0], isFrom: false);
      expect(search.fromStation.value, isNull);
      expect(search.toStation.value?.id, 1);
    });
  });

  testWidgets('booking from home to the ticket list', (tester) async {
    await openApp(tester);
    await tapOn(tester, find.byType(ScheduleCard));
    expect(find.text('Choose a class'), findsOneWidget);
    await tapOn(tester, find.text('Standard'));
    await tapOn(
        tester,
        find
            .text('Window')
            .first); // the first window seat is taken, so this is seat 4
    expect(find.text('Seat A-4 · Coach A'), findsOneWidget);
    await tapOn(tester, find.text('Continue'));

    // Nothing filled in yet, so it doesn't go on
    await tapOn(tester, find.text('Continue'));
    expect(find.text('Who is travelling?'), findsOneWidget);
    await tapOn(tester, find.text('Use my details'));
    await tapOn(tester, find.text('Continue'));
    expect(find.text('08031234567'), findsOneWidget);

    server.replies['GET /bookings'] = [
      booking(77, 'Paid', 3, paymentStatus: 'success')
    ];
    await tapOn(tester, find.text('Pay ₦3,600'));
    expect(find.text('Payment Successful!'), findsOneWidget);
    expect(find.text('77'), findsOneWidget);
    expect(find.text('Moniya'), findsOneWidget);
    expect(find.text('A-4'), findsOneWidget);
    await tapOn(tester, find.text('View Ticket'));
    expect(find.text('My tickets'), findsOneWidget);
    await tapOn(tester, find.text('Ticket #77'));
    expect(find.byType(QrImageView), findsOneWidget);
  });

  testWidgets('changing class drops the seat chosen in the other one',
      (tester) async {
    await openApp(tester);
    await tapOn(tester, find.byType(ScheduleCard));
    await tapOn(tester, find.text('Standard'));
    await tapOn(tester, find.text('Window').first);
    Get.back();
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Business'));
    expect(find.text('Tap a free seat to choose it'), findsOneWidget);
  });

  testWidgets('an unpaid booking counts down on home and can be cancelled',
      (tester) async {
    server.replies['GET /bookings'] = [booking(5, 'Pending', 6, heldFor: 0.2)];
    server.replies['POST /bookings/5/cancel'] = {'status': 'Cancelled'};
    await openApp(tester);
    expect(find.textContaining('Your seat to Moniya is held for 11:'),
        findsOneWidget);
    await tapOn(tester, find.text('Finish paying'));
    await tapOn(tester, find.text('Cancel booking'));
    server.replies['GET /bookings'] = [booking(5, 'Cancelled', 6)];
    await tester.tap(find.text('Cancel booking').last);
    await tester.pumpAndSettle();
    await settle(tester);
    expect(server.calls, contains('POST /bookings/5/cancel'));
    expect(find.text('Finish paying'), findsNothing);
  });

  testWidgets('tickets stay on screen when a refresh fails', (tester) async {
    server.replies['GET /bookings'] = [booking(5, 'Paid', 6)];
    await openApp(tester);
    Get.find<MainController>().changePage(MainController.ticketsTab);
    server.replies.remove('GET /bookings');
    await Get.find<TicketsController>().fetchTickets();
    await tester.pumpAndSettle();
    expect(find.text('Ticket #5'), findsOneWidget);
    expect(find.textContaining('Couldn\'t refresh'), findsOneWidget);
  });

  testWidgets('trip history lists trips taken, and notifications what is due',
      (tester) async {
    server.replies['GET /bookings'] = [
      booking(1, 'Paid', -200),
      booking(2, 'Cancelled', -300),
      booking(3, 'Paid', 5),
      booking(4, 'Cancelled', 50, paymentStatus: 'refund_due'),
    ];
    await openApp(tester, route: AppRoutes.TRIP_HISTORY);
    expect(find.text('Ticket #1'), findsOneWidget);
    expect(find.text('Booking #2'), findsNothing);
    expect(find.text('Ticket #3'), findsNothing);

    Get.toNamed(AppRoutes.NOTIFICATIONS);
    await tester.pumpAndSettle();
    expect(
        find.textContaining('Your train to Moniya leaves in'), findsOneWidget);
    expect(find.text('Refund due for booking #4'), findsOneWidget);
  });

  testWidgets('the Conductor speaks up before, during and after a trip',
      (tester) async {
    server.replies['GET /bookings'] = [booking(1, 'Paid', 1)];
    await openApp(tester);
    expect(find.text('Your train is nearly here'), findsOneWidget);

    Future<void> now(List<Map<String, dynamic>> bookings) async {
      server.replies['GET /bookings'] = bookings;
      await Get.find<TicketsController>().fetchTickets();
      await tester.pumpAndSettle();
    }

    await now([booking(1, 'Paid', -1)]);
    expect(find.text('You\'re on your way to Moniya'), findsOneWidget);
    await now([booking(1, 'Paid', -3)]);
    expect(find.text('Welcome to Moniya'), findsOneWidget);
    // Not hours later, and not for a seat that was never paid for
    await now([booking(1, 'Paid', -9), booking(2, 'Expired', -3)]);
    expect(find.text('Welcome to Moniya'), findsNothing);
  });

  testWidgets('dark mode is applied at once and saved', (tester) async {
    await openApp(tester, route: AppRoutes.SETTINGS);
    await tapOn(tester, find.text('Dark'));
    expect(storage.themeMode, 'dark');
    expect(Theme.of(tester.element(find.text('Appearance'))).brightness,
        Brightness.dark);
  });

  // Text that doesn't fit throws in tests, so opening each screen is the check
  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    for (final route in [
      AppRoutes.LOGIN,
      AppRoutes.REGISTER,
      AppRoutes.FORGOT_PASSWORD,
      AppRoutes.ONBOARDING,
      AppRoutes.MAIN,
      AppRoutes.MY_TICKETS,
      AppRoutes.TRIP_HISTORY,
      AppRoutes.EDIT_PROFILE,
      AppRoutes.NOTIFICATIONS,
      AppRoutes.SETTINGS,
      AppRoutes.HELP,
    ]) {
      testWidgets('$route fits a small phone with large text (${mode.name})',
          (tester) async {
        server.replies['GET /bookings'] = [
          booking(1, 'Paid', -200),
          booking(3, 'Paid', 5),
          booking(5, 'Pending', 6, heldFor: 0.2),
        ];
        await openApp(tester,
            route: route,
            mode: mode,
            size: const Size(320, 640),
            textScale: 1.3);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('booking fits a small phone with large text (${mode.name})',
        (tester) async {
      await openApp(tester,
          mode: mode, size: const Size(320, 640), textScale: 1.3);
      await tapOn(tester, find.byType(ScheduleCard));
      await tapOn(tester, find.text('Business'));
      await tapOn(tester, find.text('Window').first);
      await tapOn(tester, find.text('Continue'));
      await tapOn(tester, find.text('Use my details'));
      await tapOn(tester, find.text('Child'));
      await tapOn(tester, find.text('Continue'));
      await tapOn(tester, find.text('Pay ₦5,000'));
      expect(find.text('Payment Successful!'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
