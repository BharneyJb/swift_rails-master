import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../config/theme/app_palette.dart';
import '../controllers/onboarding_controller.dart';

class OnboardingView extends GetView<OnboardingController> {
  const OnboardingView({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: TextButton(
                  onPressed: controller.skipOnboarding,
                  child: const Text('Skip'),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: controller.pageController,
                onPageChanged: controller.onPageChanged,
                itemCount: controller.pages.length,
                itemBuilder: (context, index) {
                  final page = controller.pages[index];
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                    child: Column(
                      children: [
                        Expanded(
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(28),
                            decoration: BoxDecoration(
                              // The artwork is drawn for a light background
                              color: AppPalette.light.brandSoft,
                              borderRadius: BorderRadius.circular(28),
                            ),
                            child: Image.asset(page.image,
                                fit: BoxFit.contain, excludeFromSemantics: true),
                          ),
                        ),
                        const SizedBox(height: 28),
                        Text(page.title,
                            style: context.text.displaySmall,
                            textAlign: TextAlign.center),
                        const SizedBox(height: 8),
                        Text(
                          page.description,
                          style:
                              context.text.bodyLarge?.copyWith(color: p.muted),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Obx(() => Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    controller.pages.length,
                    (index) => AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: controller.currentPage.value == index ? 26 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: controller.currentPage.value == index
                            ? p.accent
                            : p.line,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                )),
            Padding(
              padding: const EdgeInsets.all(24),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: controller.nextPage,
                  child: Obx(() => Text(
                        controller.currentPage.value ==
                                controller.pages.length - 1
                            ? 'Get Started'
                            : 'Next',
                      )),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
