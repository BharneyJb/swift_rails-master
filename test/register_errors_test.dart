import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:dio/dio.dart' show Response;
import 'package:swyft_rails/app/core/services/api_service.dart';
import 'package:swyft_rails/app/core/services/storage_service.dart';
import 'package:swyft_rails/app/modules/auth/controllers/auth_controller.dart';
import 'package:swyft_rails/app/modules/auth/views/register_view.dart';
import 'package:swyft_rails/views/utils/form_validators.dart';

/// Refuses every registration the way the server does.
class FakeApi extends ApiService {
  ApiException error = const ApiException('', {});
  Map<String, dynamic>? sent;

  @override
  Future<Response> post(String endpoint,
      {dynamic data, queryParameters, options}) async {
    sent = data;
    throw error;
  }
}

class FakeStorage extends StorageService {}

void main() {
  late FakeApi api;
  late AuthController controller;

  setUp(() {
    Get.testMode = true;
    Get.put<StorageService>(FakeStorage());
    api = Get.put<ApiService>(FakeApi()) as FakeApi;
    controller = Get.put(AuthController());
  });
  tearDown(Get.reset);

  Future<void> openForm(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const GetMaterialApp(home: RegisterView()));
  }

  void fillIn() {
    controller.registerFirstNameController.text = 'Ada';
    controller.registerSurnameController.text = 'Obi';
    controller.registerEmailController.text = 'ada@example.com';
    controller.registerPhoneController.text = '0803 123 4567';
    controller.registerGender.value = 'Female';
    controller.registerDob.value = DateTime(1995, 5, 23);
    controller.registerNinController.text = '12345678901';
    controller.registerPasswordController.text = 'Passw0rd!x';
    controller.registerConfirmPasswordController.text = 'Passw0rd!x';
  }

  Future<void> submit(WidgetTester tester) async {
    final button = find.widgetWithText(ElevatedButton, 'Create Account');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle(const Duration(seconds: 1));
  }

  test('password message names what is missing', () {
    expect(FormValidators.registrationPassword('Password123'),
        'Password needs a symbol such as ! or @');
    expect(FormValidators.registrationPassword('Passw0rd!x'), isNull);
    expect(FormValidators.registrationPassword(r'Passw0rd\x'), isNull);
  });

  testWidgets('mistakes are marked and nothing is sent', (tester) async {
    await openForm(tester);
    fillIn();
    controller.registerFirstNameController.text = 'Mary Jane';
    controller.registerPasswordController.text = 'Password123';
    controller.registerConfirmPasswordController.text = 'Password123';
    await submit(tester);

    expect(api.sent, isNull);
    expect(find.text('Use letters only, with no spaces or hyphens'),
        findsOneWidget);
    expect(find.text('Password needs a symbol such as ! or @'), findsOneWidget);
    // Scrolled back up to the first mistake
    expect(tester.getTopLeft(find.text('First Name')).dy, inInclusiveRange(0, 700));
  });

  testWidgets('the server\'s errors show on their fields until edited',
      (tester) async {
    api.error = const ApiException(
        'x', {'email': 'That email is already in use'});
    await openForm(tester);
    fillIn();
    await submit(tester);

    expect(api.sent!['phone'], '08031234567');
    final message = find.text('That email is already in use');
    expect(message, findsOneWidget);
    expect(tester.getTopLeft(message).dy, inInclusiveRange(0, 700));

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'), 'new@example.com');
    await tester.pumpAndSettle(const Duration(seconds: 5));
    expect(message, findsNothing);
  });
}
