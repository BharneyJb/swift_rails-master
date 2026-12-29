import 'package:dio/dio.dart' show Options, RequestOptions, Response;
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:qr_flutter/qr_flutter.dart';
import 'package:swyft_rails/app/core/services/api_service.dart';
import 'package:swyft_rails/app/core/services/payment_service.dart';
import 'package:swyft_rails/app/core/services/storage_service.dart';
import 'package:swyft_rails/app/data/models/coach_model.dart';
import 'package:swyft_rails/app/data/models/schedule_model.dart';
import 'package:swyft_rails/app/data/models/seat_model.dart';
import 'package:swyft_rails/app/data/models/travel_class_model.dart';
import 'package:swyft_rails/app/modules/booking/controllers/booking_controller.dart';
import 'package:swyft_rails/app/modules/booking/views/payment_success_view.dart';
import 'package:swyft_rails/app/modules/tickets/controllers/tickets_controller.dart';
import 'package:swyft_rails/app/modules/tickets/views/my_tickets_view.dart';
import 'package:swyft_rails/app/modules/tickets/views/ticket_details_view.dart';
import 'package:swyft_rails/app/routes/app_routes.dart';

/// Stands in for the server. Like the real ApiService, it throws the message as a String.
class FakeApi extends ApiService {
  final List<String> calls = [];
  final Map<String, dynamic> replies = {};
  int _bookings = 0;

  Response _reply(String method, String url) {
    calls.add('$method $url');
    final reply = replies['$method $url'];
    if (reply is String) throw reply;
    if (reply != null) return _response(reply);
    if (method == 'POST' && url == '/bookings') {
      return _response({'bookingId': ++_bookings});
    }
    if (url == '/payments/initialize') {
      return _response({'accessCode': 'code', 'reference': 'ref'});
    }
    if (url == '/bookings') return _response([]);
    if (url.contains('/options')) return _response({'coaches': []});
    return _response({});
  }

  Response _response(dynamic data) => Response(
      requestOptions: RequestOptions(path: ''), data: data, statusCode: 200);

  @override
  Future<Response> get(String endpoint,
          {Map<String, dynamic>? queryParameters, Options? options}) async =>
      _reply('GET', endpoint);

  @override
  Future<Response> post(String endpoint,
          {dynamic data,
          Map<String, dynamic>? queryParameters,
          Options? options}) async =>
      _reply('POST', endpoint);

  int count(String call) => calls.where((c) => c == call).length;
}

const verify = 'GET /payments/verify/ref';
const paid = {'status': 'Paid'};

void main() {
  late FakeApi api;
  late Future<String> Function() checkout;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    Get.put(StorageService());
    api = FakeApi();
    Get.put<ApiService>(api);
    checkout = () async => 'success';
    Get.put(PaymentService(launchCheckout: (_) => checkout()));
  });
  tearDown(Get.reset);

  Future<void> pumpApp(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(GetMaterialApp(
      home: home,
      getPages: [
        GetPage(
            name: AppRoutes.PAYMENT_SUCCESS,
            page: () => const PaymentSuccessView()),
      ],
    ));
    await tester.pumpAndSettle();
  }

  /// Lets a snackbar finish, so no timer outlives the test.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }

  group('paying while booking', () {
    late BookingController booking;

    Future<void> chooseSeat(WidgetTester tester) async {
      await pumpApp(tester, const Scaffold());
      final seat = SeatModel(
          id: 1,
          code: 'A-1',
          coachId: 1,
          travelClassId: 1,
          status: 'Available');
      booking = Get.put(BookingController());
      booking.selectedSchedule.value = ScheduleModel.fromJson({'id': 7});
      booking.selectedTravelClass.value = TravelClassModel.fromJson(
          {'travelClassId': 1, 'adultAmount': 5000, 'childAmount': 2500});
      booking.coachesWithSeats.assignAll([
        CoachModel.fromJson({
          'id': 1,
          'code': 'A',
          'seats': [seat.toJson()]
        })
      ]);
      booking.selectSeat(seat);
    }

    testWidgets('a confirmed payment shows the ticket number', (tester) async {
      await chooseSeat(tester);
      api.replies[verify] = paid;
      await booking.startPayment();
      await tester.pumpAndSettle();
      expect(find.text('Payment Successful!'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
    });

    testWidgets('a retry reuses the booking that holds the seat',
        (tester) async {
      await chooseSeat(tester);
      api.replies[verify] = 'Payment was not successful';
      await booking.startPayment();
      await settle(tester);
      expect(find.text('Payment Successful!'), findsNothing);

      api.replies[verify] = paid;
      await booking.startPayment();
      await tester.pumpAndSettle();
      expect(api.count('POST /bookings'), 1);
      expect(api.count('POST /payments/initialize'), 2);
      expect(find.text('Payment Successful!'), findsOneWidget);
    });

    testWidgets('changing details cancels the old booking first',
        (tester) async {
      await chooseSeat(tester);
      api.replies[verify] = 'Payment was not successful';
      await booking.startPayment();
      await settle(tester);

      booking.passengerType.value = 'Child';
      await booking.startPayment();
      await settle(tester);
      final writes = api.calls.where((c) => c.contains('/bookings')).toList();
      expect(writes,
          ['POST /bookings', 'POST /bookings/1/cancel', 'POST /bookings']);
      expect(booking.bookingId.value, '2');
    });

    testWidgets('tapping twice books once', (tester) async {
      await chooseSeat(tester);
      api.replies[verify] = paid;
      await Future.wait([booking.startPayment(), booking.startPayment()]);
      await tester.pumpAndSettle();
      expect(api.count('POST /bookings'), 1);
    });

    testWidgets('a taken seat is explained and the seat map refreshed',
        (tester) async {
      await chooseSeat(tester);
      api.replies['POST /bookings'] = 'Sorry, that seat has just been booked.';
      await booking.startPayment();
      await tester.pump(const Duration(seconds: 1));
      expect(
          find.text('Sorry, that seat has just been booked.'), findsOneWidget);
      expect(api.count('GET /schedules/7/options'), 1);
      expect(api.count('POST /payments/initialize'), 0);
      await settle(tester);
    });
  });

  group('PaymentService', () {
    test('does not open the checkout if an earlier payment went through',
        () async {
      api.replies['POST /payments/initialize'] = paid;
      checkout = () => fail('checkout opened');
      expect((await Get.find<PaymentService>().pay(1)).isPaid, isTrue);
    });

    test('trusts the server, not the checkout', () async {
      final service = Get.find<PaymentService>();
      api.replies[verify] = 'Payment was not successful';
      final unconfirmed = await service.pay(1);
      expect(unconfirmed.isPaid, isFalse);
      expect(unconfirmed.message, contains('before paying again'));

      api.replies[verify] = paid;
      checkout = () async => 'cancelled';
      expect((await service.pay(1)).isPaid, isTrue);
      checkout = () async => throw Exception('checkout crashed');
      expect((await service.pay(1)).isPaid, isTrue);
    });
  });

  group('ticket screens', () {
    Map<String, dynamic> ticket(String? status, [String? paymentStatus]) => {
          'id': 42,
          'status': status,
          'paymentStatus': paymentStatus,
          'totalAmount': 5000,
        };

    Future<void> open(WidgetTester tester, Map<String, dynamic> data) async {
      Get.put(TicketsController());
      await pumpApp(tester, TicketDetailsView(ticket: data));
    }

    testWidgets('a paid booking shows the amount paid and a QR code',
        (tester) async {
      await open(tester, ticket('Paid', 'success'));
      expect(find.text('Amount Paid: '), findsOneWidget);
      expect(find.byType(QrImageView), findsOneWidget);
      expect(find.text('Complete Payment'), findsNothing);
    });

    for (final status in ['Pending', 'Expired']) {
      testWidgets('a $status booking has no QR code and can be paid',
          (tester) async {
        await open(tester, ticket(status, 'failed'));
        expect(find.text('Amount Due: '), findsOneWidget);
        expect(find.text('Amount Paid: '), findsNothing);
        expect(find.byType(QrImageView), findsNothing);

        api.replies[verify] = paid;
        await tester.tap(find.text('Complete Payment'));
        await tester.pumpAndSettle();
        expect(find.text('Payment Successful!'), findsOneWidget);
        expect(find.text('42'), findsOneWidget);
      });
    }

    for (final data in [
      ticket('Cancelled', 'unpaid'),
      ticket('Cancelled', 'refund_due'),
      ticket(null), // a server that doesn't send a status yet
    ]) {
      testWidgets(
          'status ${data['status']}/${data['paymentStatus']} is not a ticket',
          (tester) async {
        await open(tester, data);
        expect(find.byType(QrImageView), findsNothing);
        expect(find.text('Complete Payment'), findsNothing);
        expect(
            find.textContaining('contact support'),
            data['paymentStatus'] == 'refund_due'
                ? findsOneWidget
                : findsNothing);
      });
    }

    testWidgets('the list tells tickets from unpaid bookings', (tester) async {
      api.replies['GET /bookings'] = [
        {...ticket('Paid'), 'id': 1},
        {...ticket('Pending'), 'id': 2},
      ];
      Get.put(TicketsController());
      await pumpApp(tester, const MyTicketsView());
      expect(find.text('Ticket #1'), findsOneWidget);
      expect(find.text('Booking #2'), findsOneWidget);
      expect(find.text('Awaiting payment'), findsOneWidget);
    });
  });
}
