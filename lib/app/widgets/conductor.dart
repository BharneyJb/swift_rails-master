import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../config/theme/app_palette.dart';
import 'app_widgets.dart';
import 'svg_path.dart';

enum ConductorMood {
  /// Greeting someone, or telling them something.
  hello,

  /// Good news, such as an arrival.
  happy,

  /// Something has gone wrong.
  sorry,
}

/// The Conductor: the front of the train as a friendly face. It pops up when it
/// first appears, then blinks now and then. It keeps still when the phone is
/// set to reduce motion.
class Conductor extends StatefulWidget {
  final ConductorMood mood;
  final double size;
  const Conductor(this.mood, {super.key, this.size = 56});

  @override
  State<Conductor> createState() => _ConductorState();
}

class _ConductorState extends State<Conductor> with TickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1400));
  late final AnimationController _blink = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 220));
  Timer? _nextBlink;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _nextBlink?.cancel();
      _nextBlink = null;
      _enter.value = 1;
      return;
    }
    if (_enter.isDismissed) _enter.forward();
    _nextBlink ??= Timer.periodic(
        const Duration(seconds: 4), (_) => _blink.forward(from: 0));
  }

  @override
  void didUpdateWidget(Conductor old) {
    super.didUpdateWidget(old);
    if (old.mood != widget.mood && !MediaQuery.disableAnimationsOf(context)) {
      _enter.forward(from: 0.4);
    }
  }

  @override
  void dispose() {
    _nextBlink?.cancel();
    _enter.dispose();
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(widget.size * 0.3),
          child: CustomPaint(
            size: Size.square(widget.size),
            painter: _ConductorPainter(widget.mood, _enter, _blink),
          ),
        ),
      );
}

class _ConductorPainter extends CustomPainter {
  static const _yellow = Color(0xFFFFC533);
  static const _violet = Color(0xFF5B2BD9);
  static const _night = Color(0xFF2A1159);

  static final _head = parseSvgPath(
      'M100 14C152 14 172 56 176 112L182 230H18L24 112C28 56 48 14 100 14Z');
  static final _stripe =
      parseSvgPath('M22 150C60 176 140 176 178 150L182 230H18Z');
  static final _windscreen =
      parseSvgPath('M100 40C136 40 148 62 150 92C151 108 138 114 100 114'
          'C62 114 49 108 50 92C52 62 64 40 100 40Z');

  final ConductorMood mood;
  final Animation<double> enter;
  final Animation<double> blink;
  _ConductorPainter(this.mood, this.enter, this.blink)
      : super(repaint: Listenable.merge([enter, blink]));

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.width / 200)
      ..drawRect(const Rect.fromLTWH(0, 0, 200, 200), Paint()..color = _yellow);

    final rise = const Interval(0, 0.55, curve: Curves.easeOutBack)
        .transform(enter.value);
    canvas.translate(0, 190 * (1 - rise));
    // What it does once it is up: nods hello, hops for joy, or bows its head
    final act = const Interval(0.5, 1).transform(enter.value);
    switch (mood) {
      case ConductorMood.hello:
        _turn(canvas, sin(act * pi * 4) * (1 - act) * 0.12);
      case ConductorMood.happy:
        canvas.translate(0, -sin(act * pi * 2).abs() * (1 - act) * 26);
      case ConductorMood.sorry:
        _turn(canvas, Curves.easeInOut.transform(act) * 0.07);
        canvas.translate(0, Curves.easeInOut.transform(act) * 8);
    }

    final yellow = Paint()..color = _yellow;
    canvas
      ..drawPath(_head, Paint()..color = Colors.white)
      ..drawPath(_stripe, Paint()..color = _violet)
      ..drawPath(_windscreen, Paint()..color = _night)
      ..drawCircle(const Offset(46, 136), 9, yellow)
      ..drawCircle(const Offset(154, 136), 9, yellow);
    _eyes(canvas);
    _mouth(canvas);
  }

  void _turn(Canvas canvas, double angle) => canvas
    ..translate(100, 200)
    ..rotate(angle)
    ..translate(-100, -200);

  static Paint _line(Color color, double width) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..color = color;

  void _eyes(Canvas canvas) {
    if (mood == ConductorMood.happy) {
      for (final x in [80.0, 120.0]) {
        canvas.drawPath(
            Path()
              ..moveTo(x - 11, 88)
              ..quadraticBezierTo(x, 68, x + 11, 88),
            _line(_yellow, 7));
      }
      return;
    }

    final isSorry = mood == ConductorMood.sorry;
    // Shut halfway through, open at both ends
    final open = 1 - sin(blink.value * pi) * 0.92;
    for (final side in [-1.0, 1.0]) {
      final eye = Offset(100 + 20 * side, isSorry ? 88 : 82);
      canvas.drawOval(
          Rect.fromCenter(
              center: eye, width: 18, height: (isSorry ? 20 : 26) * open),
          Paint()..color = _yellow);
      if (isSorry) {
        // Eyebrows, raised in the middle
        canvas.drawLine(Offset(100 + 10 * side, 62),
            Offset(100 + 31 * side, 70), _line(_yellow, 5));
      }
    }
  }

  void _mouth(Canvas canvas) {
    switch (mood) {
      case ConductorMood.hello:
        canvas.drawPath(
            Path()
              ..moveTo(84, 134)
              ..quadraticBezierTo(100, 146, 116, 134),
            _line(_night, 7));
      case ConductorMood.happy:
        canvas.drawPath(
            Path()
              ..moveTo(80, 128)
              ..lineTo(120, 128)
              ..quadraticBezierTo(116, 154, 100, 154)
              ..quadraticBezierTo(84, 154, 80, 128)
              ..close(),
            Paint()..color = _night);
      case ConductorMood.sorry:
        canvas.drawPath(
            Path()
              ..moveTo(86, 142)
              ..quadraticBezierTo(100, 131, 114, 142),
            _line(_night, 7));
    }
  }

  @override
  bool shouldRepaint(_ConductorPainter old) =>
      old.mood != mood || old.enter != enter || old.blink != blink;
}

/// A message from the Conductor.
class ConductorNote extends StatelessWidget {
  final ConductorMood mood;
  final String title;
  final String message;
  final VoidCallback? onTap;

  const ConductorNote({
    super.key,
    required this.mood,
    required this.title,
    required this.message,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => AppPanel(
        onTap: onTap,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Conductor(mood),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.text.titleMedium),
                  const SizedBox(height: 2),
                  Text(message, style: context.text.bodySmall),
                ],
              ),
            ),
          ],
        ),
      );
}
