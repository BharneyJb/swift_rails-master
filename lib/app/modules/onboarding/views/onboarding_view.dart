import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../config/theme/app_palette.dart';
import '../controllers/onboarding_controller.dart';
import '../widgets/seat_preview.dart';

class OnboardingView extends GetView<OnboardingController> {
  const OnboardingView({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    // Loaded early so that no page appears blank while swiping
    for (final page in controller.pages) {
      precacheImage(AssetImage(page.image), context);
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light
          .copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        body: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  PageView.builder(
                    controller: controller.pageController,
                    onPageChanged: controller.onPageChanged,
                    itemCount: controller.pages.length,
                    itemBuilder: (context, index) =>
                        _Page(page: controller.pages[index]),
                  ),
                  Positioned(
                    top: MediaQuery.paddingOf(context).top + 8,
                    right: 12,
                    child: TextButton(
                      onPressed: controller.skipOnboarding,
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: const Color(0x73120C1E),
                      ),
                      child: const Text('Skip'),
                    ),
                  ),
                ],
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
              padding: EdgeInsets.fromLTRB(
                  24, 24, 24, 24 + MediaQuery.paddingOf(context).bottom),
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

class _Page extends StatelessWidget {
  final OnboardingModel page;
  const _Page({required this.page});

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      page.image,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      excludeFromSemantics: true,
    );
    return Column(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius:
                const BorderRadius.vertical(bottom: Radius.circular(32)),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (MediaQuery.disableAnimationsOf(context))
                  image
                else
                  // Settles slowly, like a camera coming to rest
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 1.1, end: 1),
                    duration: const Duration(seconds: 5),
                    curve: Curves.easeOutCubic,
                    builder: (_, scale, child) =>
                        Transform.scale(scale: scale, child: child),
                    child: image,
                  ),
                if (page.showsSeats)
                  const ExcludeSemantics(
                    child: FractionallySizedBox(
                      alignment: Alignment(0, 0.86),
                      widthFactor: 0.8,
                      heightFactor: 0.54,
                      child: FittedBox(child: SeatPreview()),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
          child: Column(
            children: [
              Text(page.title,
                  style: context.text.displaySmall,
                  textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(
                page.description,
                style: context.text.bodyLarge
                    ?.copyWith(color: context.palette.muted),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
