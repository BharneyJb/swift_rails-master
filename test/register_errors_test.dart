import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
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
    FlutterSecureStorage.setMockInitialValues({});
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

  Future<void> press(WidgetTester tester, String label) async {
    await tester.tap(find.widgetWithText(ElevatedButton, label));
    await tester.pumpAndSettle(const Duration(seconds: 1));
  }

  test('password message names what is missing', () {
    expect(FormValidators.registrationPassword('Password123'),
        'Password needs a symbol such as ! or @');
    expect(FormValidators.registrationPassword('Passw0rd!x'), isNull);
    expect(FormValidators.registrationPassword(r'Passw0rd\x'), isNull);
  });

  testWidgets('each step is checked before the next one', (tester) async {
    await openForm(tester);
    await press(tester, 'Continue');
    expect(find.text('First name is required'), findsOneWidget);
    expect(find.text('Please select your date of birth'), findsOneWidget);
    expect(find.text('Please select gender'), findsOneWidget);

    fillIn();
    controller.registerFirstNameController.text = 'Mary Jane';
    controller.registerPasswordController.text = 'Password123';
    controller.registerConfirmPasswordController.text = 'Password123';
    await tester.pumpAndSettle();
    await press(tester, 'Continue');
    expect(find.text('Use letters only, with no spaces or hyphens'),
        findsOneWidget);

    controller.registerFirstNameController.text = 'Mary';
    await press(tester, 'Continue');
    expect(find.text('Your contact and ID'), findsOneWidget);
    await press(tester, 'Continue');
    await press(tester, 'Create account');
    expect(find.text('Password needs a symbol such as ! or @'), findsOneWidget);
    expect(api.sent, isNull);
  });

  testWidgets('back goes to the step before and keeps what was typed',
      (tester) async {
    await openForm(tester);
    fillIn();
    await tester.pumpAndSettle();
    await press(tester, 'Continue');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('About you'), findsOneWidget);
    expect(find.text('Ada'), findsOneWidget);
    expect(find.text('23 May 1995'), findsOneWidget);
  });

  testWidgets('the server\'s errors open their step and show until edited',
      (tester) async {
    api.error =
        const ApiException('x', {'email': 'That email is already in use'});
    await openForm(tester);
    fillIn();
    await tester.pumpAndSettle();
    await press(tester, 'Continue');
    await press(tester, 'Continue');
    await press(tester, 'Create account');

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
