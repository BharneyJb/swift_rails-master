import 'package:flutter/material.dart';
import '../config/theme/app_palette.dart';

/// The train at dusk, behind the purple headers. The sky is dark on the left
/// so that white text stays readable there.
class TrainBackdrop extends StatelessWidget {
  const TrainBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    final hero = context.palette.hero;
    return ExcludeSemantics(
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [hero.withAlpha(0), hero.withAlpha(0), hero],
            stops: const [0, 0.78, 1],
          ),
        ),
        child: Image.asset(
          'assets/images/train_dusk.webp',
          fit: BoxFit.cover,
          // Keeps the whole front of the train in view on wide screens
          alignment: const Alignment(1, 0.32),
          width: double.infinity,
          height: double.infinity,
        ),
      ),
    );
  }
}
