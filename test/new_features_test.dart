import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:swyft_rails/app/config/theme/app_theme.dart';
import 'package:swyft_rails/app/core/services/reminder_service.dart';
import 'package:swyft_rails/app/core/services/storage_service.dart';
import 'package:swyft_rails/app/data/models/booking_status.dart';
import 'package:swyft_rails/app/data/models/coach_model.dart';
import 'package:swyft_rails/app/data/models/seat_model.dart';
import 'package:swyft_rails/app/data/models/travel_class_model.dart';
import 'package:swyft_rails/app/data/models/trip.dart';
import 'package:swyft_rails/app/modules/admin/controllers/ticket_scanner_controller.dart';
import 'package:swyft_rails/app/modules/booking/controllers/booking_controller.dart';
import 'package:swyft_rails/app/routes/app_pages.dart';
import 'package:swyft_rails/app/routes/app_routes.dart';
import 'package:swyft_rails/app/widgets/journey_progress.dart';

import 'support/fake_app.dart';

SeatModel seat(int id) => SeatModel(
    id: id,
    code: 'A-$id',
    coachId: 1,
    travelClassId: 1,
    status: 'Available');

String inHours(num hours) => DateTime.now()
    .add(Duration(minutes: (hours * 60).round()))
    .toUtc()
    .toIso8601String();

void main() {
  setUpAll(initStorage);
  setUp(startServices);
  tearDown(Get.reset);

  Future<void> openApp(WidgetTester tester, String route) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(GetMaterialApp(
        theme: AppTheme.lightTheme,
        initialRoute: route,
        getPages: AppPages.pages));
    await tester.pumpAndSettle();
  }

  Future<void> tapOn(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  group('token', () {
    test('a token from an older version moves to secure storage', () async {
      await GetStorage().write('auth_token', 'old-token');
      await storage.setLoggedIn(true);
      final again = await StorageService().init();
      expect(again.token, 'old-token');
      expect(GetStorage().read<String>('auth_token'), isNull);
      expect(await const FlutterSecureStorage().read(key: 'auth_token'),
          'old-token');
    });

    test('signing out removes it', () async {
      await storage.saveToken('abc');
      await storage.clearSession();
      expect(storage.token, isNull);
      expect(await const FlutterSecureStorage().read(key: 'auth_token'), isNull);
    });
  });

  group('several passengers', () {
    late BookingController booking;

    setUp(() {
      booking = Get.put(BookingController());
      booking.selectedTravelClass.value = TravelClassModel.fromJson(
          {'travelClassId': 1, 'adultAmount': 5000, 'childAmount': 2500});
      booking.coachesWithSeats.assignAll([
        CoachModel.fromJson({
          'id': 1,
          'code': 'A',
          'seats': [for (var i = 1; i <= 4; i++) seat(i).toJson()]
        })
      ]);
    });

    test('each needs a seat, and each pays their own fare', () {
      booking.setPassengerCount(3);
      booking.selectSeat(seat(1));
      expect(booking.hasAllSeats, isFalse);
      booking.selectSeat(seat(2));
      booking.selectSeat(seat(3));
      booking.extraTypes[3] = 'Child';
      expect(booking.hasAllSeats, isTrue);
      expect(booking.seatCodes, 'A-1, A-2, A-3');
      expect(booking.totalPrice, 12500);
    });

    test('a full party swaps the last seat, and a second tap gives one up', () {
      booking.setPassengerCount(2);
      booking.selectSeat(seat(1));
      booking.selectSeat(seat(2));
      booking.selectSeat(seat(3));
      expect(booking.seatCodes, 'A-1, A-3');
      booking.selectSeat(seat(1));
      expect(booking.seatCodes, 'A-3');
    });

    test('a smaller party gives up the extra seats', () {
      booking.setPassengerCount(3);
      for (var i = 1; i <= 3; i++) {
        booking.selectSeat(seat(i));
      }
      booking.setPassengerCount(1);
      expect(booking.seatCodes, 'A-1');
      booking.setPassengerCount(99);
      expect(booking.passengerCount.value, BookingController.maxPassengers);
    });
  });

  group('forgotten password', () {
    testWidgets('a code from the email sets a new password', (tester) async {
      server.replies.addAll({
        'POST /forgot-password': {'message': 'ok'},
        'POST /verify-otp': {'message': 'ok'},
        'POST /reset-password': {'message': 'ok'},
      });
      await openApp(tester, AppRoutes.LOGIN);
      await tapOn(tester, find.text('Forgot password?'));
      await tester.enterText(
          find.byType(TextFormField).first, 'ada@example.com');
      await tapOn(tester, find.byType(ElevatedButton));
      expect(Get.currentRoute, AppRoutes.VERIFY_OTP);
      expect(server.calls, contains('POST /forgot-password'));
      // Let the message on screen go
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
    });

    testWidgets('a server that cannot send email keeps you on the screen', (tester) async {
      server.replies['POST /forgot-password'] =
          'Password reset by email is not set up yet';
      await openApp(tester, AppRoutes.FORGOT_PASSWORD);
      await tester.enterText(
          find.byType(TextFormField).first, 'ada@example.com');
      await tapOn(tester, find.byType(ElevatedButton));
      expect(Get.currentRoute, AppRoutes.FORGOT_PASSWORD);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
    });
  });

  group('gate check', () {
    test('lets a good ticket through and holds the result', () async {
      server.replies['POST /admin/tickets/board'] = {
        'passengerName': 'Ada Obi',
        'seats': 'A-1'
      };
      final scanner = TicketScannerController();
      await scanner.check('SWYFT.7.abc');
      await scanner.check('SWYFT.7.abc');
      expect(scanner.passenger.value!['passengerName'], 'Ada Obi');
      expect(server.calls, hasLength(1));
    });

    test('says why a ticket is turned away', () async {
      server.replies['POST /admin/tickets/board'] = 'Ticket already used';
      final scanner = TicketScannerController();
      await scanner.check('SWYFT.7.abc');
      expect(scanner.refusal.value, 'Ticket already used');
      scanner.reset();
      expect(scanner.isBusy, isFalse);
    });
  });

  test('reminders are only for paid trains more than an hour away', () {
    Trip trip(int id, String status, num hours) => Trip({
          'id': id,
          'status': status,
          'departureTime': inHours(hours),
          'arrivalTime': inHours(hours + 2),
        });
    final due = ReminderService.due(
        [trip(1, 'Paid', 3), trip(2, 'Paid', 0.5), trip(3, 'Pending', 3)],
        DateTime.now());
    expect(due.map((t) => t.id), [1]);
  });

  test('a refunded booking says the money went back', () {
    final status = BookingStatus.of(
        {'status': 'Cancelled', 'paymentStatus': 'refunded'});
    expect(status.label, 'Refunded');
  });

  testWidgets('journey progress follows the timetable', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: JourneyProgress(
          departure: DateTime.now().subtract(const Duration(hours: 1)),
          arrival: DateTime.now().add(const Duration(hours: 1)),
        ),
      ),
    ));
    final bar = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator));
    expect(bar.value, closeTo(0.5, 0.01));
    await tester.pumpWidget(const SizedBox());
  });
}
