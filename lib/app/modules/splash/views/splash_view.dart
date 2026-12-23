import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../config/theme/app_palette.dart';
import '../controllers/splash_controller.dart';

class SplashView extends GetView<SplashController> {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    final hero = context.palette.hero;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light
          .copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: hero,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Fades in, because the phone's own launch screen is plain purple
            Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                heightFactor: 0.5,
                widthFactor: 1,
                child: Image.asset(
                  'assets/images/train_dusk.webp',
                  fit: BoxFit.cover,
                  alignment: const Alignment(0.86, 0),
                  excludeFromSemantics: true,
                  frameBuilder: (_, child, frame, __) => AnimatedOpacity(
                    opacity: frame == null ? 0 : 1,
                    duration: const Duration(milliseconds: 500),
                    child: DecoratedBox(
                      position: DecorationPosition.foreground,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [hero, hero.withAlpha(0)],
                          stops: const [0, 0.45],
                        ),
                      ),
                      child: child,
                    ),
                  ),
                ),
              ),
            ),
            Align(
              alignment: const Alignment(0, -0.3),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset('assets/images/logo_stacked.png',
                      width: 200, semanticLabel: 'SwyftRails'),
                  const SizedBox(height: 16),
                  Text(
                    'Your Journey, Our Priority',
                    style:
                        context.text.bodyLarge?.copyWith(color: Colors.white),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
