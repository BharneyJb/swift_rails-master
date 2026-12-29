import 'package:dio/dio.dart' show Options, RequestOptions, Response;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:get_storage/get_storage.dart';
import 'package:swyft_rails/app/core/services/api_service.dart';
import 'package:swyft_rails/app/core/services/storage_service.dart';
import 'package:swyft_rails/app/data/models/station_model.dart';
import 'package:swyft_rails/app/modules/admin/views/admin_dashboard_view.dart';
import 'package:swyft_rails/app/modules/admin/views/admin_login_view.dart';
import 'package:swyft_rails/app/modules/admin/views/manage_bookings_view.dart';
import 'package:swyft_rails/app/routes/app_pages.dart';
import 'package:swyft_rails/app/routes/app_routes.dart';

/// Answers from a fixed map and records every request.
class FakeApi extends ApiService {
  final List<String> calls = [];
  final Map<String, dynamic> replies = {
    'POST /admin/login': {'token': 'staff-token'},
    'POST /admin/bookings/7/cancel': {'message': 'Booking cancelled'},
    'GET /admin/trains': [
      {'id': 1, 'code': 'T1'}
    ],
    'GET /admin/stations': [
      {'id': 1, 'stationCode': 'LAG', 'name': 'Lagos', 'city': 'Lagos'}
    ],
    'GET /admin/bookings': [
      {
        'id': 7,
        'passengerName': 'Ada Obi',
        'trainName': 'T1',
        'fromStation': 'Lagos',
        'toStation': 'Ibadan',
        'departureTime': '2030-01-01T09:00:00.000Z',
        'seats': 'A-1, A-2',
        'totalAmount': 7500,
        'status': 'Paid',
        'paymentStatus': 'success',
      },
      {'id': 6, 'passengerName': 'Bola Ade', 'status': 'Pending'},
    ],
    'GET /admin/schedules': [],
  };

  Response _reply(String method, String endpoint) {
    final call = '$method $endpoint';
    calls.add(call);
    if (!replies.containsKey(call)) throw 'Unexpected request: $call';
    return Response(
      requestOptions: RequestOptions(path: endpoint),
      statusCode: 200,
      data: replies[call],
    );
  }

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
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeApi api;
  late StorageService storage;

  setUpAll(() async {
    // GetStorage asks path_provider where to keep its file
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => '.dart_tool/test_storage',
    );
    await GetStorage.init();
  });

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    Get.testMode = true;
    storage = Get.put(await StorageService().init());
    await storage.clearSession();
    api = Get.put<ApiService>(FakeApi()) as FakeApi;
  });

  tearDown(Get.reset);

  Future<void> openApp(WidgetTester tester, String route) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
        GetMaterialApp(initialRoute: route, getPages: AppPages.pages));
    await tester.pumpAndSettle();
  }

  testWidgets('staff sign in from the login screen and see bookings',
      (tester) async {
    await openApp(tester, AppRoutes.LOGIN);
    await tester.tap(find.text('Staff sign in'));
    await tester.pumpAndSettle();

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Staff email'), 'ada@example.com');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'), 'secret-password');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.byType(AdminDashboardView), findsOneWidget);
    expect(storage.token, 'staff-token');
    expect(storage.isStaff, isTrue);

    await tester.tap(find.text('Manage Bookings'));
    await tester.pumpAndSettle();
    expect(find.text('Ada Obi'), findsOneWidget);
    expect(find.text('Lagos to Ibadan'), findsOneWidget);
    expect(find.text('₦7,500'), findsOneWidget);
    expect(find.text('Bola Ade'), findsOneWidget);

    await tester.ensureVisible(find.byTooltip('Cancel booking').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Cancel booking').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('due a refund'), findsOneWidget);
    await tester.tap(find.text('Cancel booking'));
    await tester.pumpAndSettle(const Duration(seconds: 5));
    expect(api.calls, contains('POST /admin/bookings/7/cancel'));

    expect(api.calls.every((call) => call.contains(' /admin/')), isTrue,
        reason: 'staff screens must not call passenger endpoints: ${api.calls}');
  });

  testWidgets('signed-out visitors are sent to the staff sign-in',
      (tester) async {
    await openApp(tester, AppRoutes.LOGIN);
    Get.toNamed(AppRoutes.MANAGE_BOOKINGS);
    await tester.pumpAndSettle();
    expect(find.byType(AdminLoginView), findsOneWidget);
    expect(api.calls, isEmpty);
  });

  testWidgets('a signed-in passenger cannot open a staff screen',
      (tester) async {
    await storage.saveUserData({'id': 1, 'email': 'ada@example.com'});
    await storage.setLoggedIn(true);
    await openApp(tester, AppRoutes.LOGIN);
    Get.toNamed(AppRoutes.MANAGE_BOOKINGS);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ManageBookingsView), findsNothing);
    expect(api.calls, isNot(contains('GET /admin/bookings')));
    // Let the message on screen go. Settling in 5 second steps would land on
    // every blink of the Conductor and never finish.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  test('stations use the server\'s stationCode field both ways', () {
    final station = StationModel.fromJson(
        {'id': 1, 'stationCode': 'LAG', 'name': 'Lagos', 'city': 'Lagos'});
    expect(station.code, 'LAG');
    expect(station.toJson(),
        {'stationCode': 'LAG', 'name': 'Lagos', 'city': 'Lagos'});
  });
}
