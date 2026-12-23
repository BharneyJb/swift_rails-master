import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:swyft_rails/app/modules/auth/views/login_view.dart';
import 'package:swyft_rails/app/modules/onboarding/views/onboarding_view.dart';
import 'package:swyft_rails/main.dart';

import 'support/fake_app.dart';

void main() {
  setUpAll(initStorage);
  setUp(() => startServices());
  tearDown(Get.reset);

  testWidgets('a new user goes from the logo to onboarding to login',
      (tester) async {
    await tester.pumpWidget(const SwiftRailsApp());
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingView), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginView), findsOneWidget);
  });

  testWidgets('the saved appearance is used on start-up', (tester) async {
    await storage.saveThemeMode('dark');
    await tester.pumpWidget(const SwiftRailsApp());
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(OnboardingView));
    expect(Theme.of(context).brightness, Brightness.dark);
  });
}
