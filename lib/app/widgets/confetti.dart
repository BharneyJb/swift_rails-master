import 'dart:math';
import 'package:flutter/material.dart';
import '../config/theme/app_palette.dart';

/// Paper pieces that fall once over [child]. Left out when the phone is set to
/// reduce motion.
class Confetti extends StatefulWidget {
  final Widget child;
  const Confetti({super.key, required this.child});

  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fall = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2800));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_fall.isDismissed && !MediaQuery.disableAnimationsOf(context)) {
      _fall.forward();
    }
  }

  @override
  void dispose() {
    _fall.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return CustomPaint(
      foregroundPainter:
          _ConfettiPainter(_fall, [p.accent, p.brand, p.success, Colors.white]),
      child: widget.child,
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  final Animation<double> fall;
  final List<Color> colors;
  _ConfettiPainter(this.fall, this.colors) : super(repaint: fall);

  @override
  void paint(Canvas canvas, Size size) {
    if (!fall.isAnimating) return;
    // The same seed each frame, so that every piece keeps its own path
    final random = Random(7);
    final paint = Paint();
    for (var i = 0; i < 70; i++) {
      final x = random.nextDouble() * size.width;
      final start = random.nextDouble() * 0.35;
      final speed = 0.7 + random.nextDouble() * 0.6;
      final sway = (random.nextDouble() - 0.5) * 60;
      final spin = (random.nextDouble() - 0.5) * 16;
      final width = 5 + random.nextDouble() * 5;
      final t = ((fall.value - start) / (1 - start)).clamp(0.0, 1.0);
      if (t == 0) continue;
      canvas
        ..save()
        ..translate(
            x + sin(t * pi * 2) * sway, -20 + (size.height * 0.8) * t * speed)
        ..rotate(spin * t);
      paint.color = colors[i % colors.length]
          .withValues(alpha: t < 0.7 ? 1 : (1 - t) / 0.3);
      canvas
        ..drawRect(
            Rect.fromCenter(
                center: Offset.zero, width: width, height: width * 1.7),
            paint)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.colors != colors;
}
