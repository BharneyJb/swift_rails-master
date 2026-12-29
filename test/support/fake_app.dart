import 'dart:io';
import 'package:dio/dio.dart' show Options, RequestOptions, Response;
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:get_storage/get_storage.dart';
import 'package:swyft_rails/app/core/services/api_service.dart';
import 'package:swyft_rails/app/core/services/payment_service.dart';
import 'package:swyft_rails/app/core/services/storage_service.dart';

/// Answers from a map of "GET /path" to data, and records every request. A
/// String reply is thrown as an error, and so is anything not in the map.
class FakeServer extends ApiService {
  final List<String> calls = [];
  final Map<String, dynamic> replies = {};

  Response _reply(String method, String endpoint) {
    final call = '$method $endpoint';
    calls.add(call);
    final reply = replies[call] ?? 'No internet connection';
    if (reply is String) throw ApiException(reply);
    return Response(
        requestOptions: RequestOptions(path: endpoint),
        statusCode: 200,
        data: reply);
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

late FakeServer server;
late StorageService storage;

/// Call once, in setUpAll.
Future<void> initStorage() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await _loadFonts();
  // GetStorage asks path_provider where to keep its file. Test files run at the
  // same time, so each needs its own.
  final folder = Directory.systemTemp.createTempSync('swyft_rails_test');
  addTearDown(() => folder.deleteSync(recursive: true));
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (call) async => folder.path,
  );
  await GetStorage.init();
}

/// Starts each test with empty storage and a server that knows nothing.
Future<void> startServices() async {
  FlutterSecureStorage.setMockInitialValues({});
  storage = Get.put(await StorageService().init());
  await storage.clearAll();
  server = Get.put<ApiService>(FakeServer()) as FakeServer;
  Get.put(PaymentService(launchCheckout: (_) async => 'success'));
}

/// Tests normally draw every letter as a wide square. The app's own fonts show
/// whether text really fits.
Future<void> _loadFonts() async {
  for (final family in ['Outfit', 'Inter']) {
    final loader = FontLoader(family);
    for (final weight in [400, 500, 600, 700]) {
      loader.addFont(rootBundle.load('assets/fonts/$family-$weight.ttf'));
    }
    await loader.load();
  }
}
