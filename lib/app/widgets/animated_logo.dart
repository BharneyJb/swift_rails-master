import 'package:flutter/material.dart';
import 'logo_paths.dart';
import 'svg_path.dart';

/// The logo for dark backgrounds, drawing itself: the two tickets are traced
/// like lines on a route map, the train pulls in, and the name follows.
/// Shows the finished logo at once when the phone is set to reduce motion.
class AnimatedLogo extends StatefulWidget {
  static const duration = Duration(milliseconds: 1600);

  final double width;
  const AnimatedLogo({super.key, required this.width});

  @override
  State<AnimatedLogo> createState() => _AnimatedLogoState();
}

class _AnimatedLogoState extends State<AnimatedLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _draw =
      AnimationController(vsync: this, duration: AnimatedLogo.duration);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _draw.value = 1;
    } else if (_draw.isDismissed) {
      _draw.forward();
    }
  }

  @override
  void dispose() {
    _draw.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        image: true,
        label: 'SwyftRails',
        child: CustomPaint(
          size: Size(widget.width,
              widget.width * _LogoPainter.height / _LogoPainter.width),
          painter: _LogoPainter(_draw),
        ),
      );
}

class _LogoPainter extends CustomPainter {
  // The size of the logo file
  static const width = 202.53;
  static const height = 153.81;

  static const _orange = Color(0xFFF0922B);
  static const _trace = Cubic(0.6, 0, 0.2, 1);

  static final _behind = parseSvgPath(ticketBehind);
  static final _body = parseSvgPath(ticketBody);
  // The train's windows are drawn inside it, so even-odd keeps them solid
  static final _train = parseSvgPath(ticketTrain)
    ..fillType = PathFillType.evenOdd;
  static final _rail = parseSvgPath(ticketRail);
  static final _barcode = parseSvgPath(ticketBarcode);
  static final _tear = parseSvgPath(ticketTear);
  static final _name = parseSvgPath(logoName);

  final Animation<double> time;
  _LogoPainter(this.time) : super(repaint: time);

  /// How far along the part between [from] and [to] is, from 0 to 1.
  double _part(double from, double to, [Curve curve = Curves.easeOut]) =>
      Interval(from, to, curve: curve).transform(time.value);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / width);
    canvas
      ..save()
      ..translate(30.705, 0)
      ..scale(1.12);

    final fill = _part(0.42, 0.58);
    canvas.drawPath(_behind, Paint()..color = _orange.withValues(alpha: fill));
    _outline(canvas, _behind, _orange, _part(0, 0.5, _trace), 1 - fill);
    _ticket(canvas, fill);
    _outline(canvas, _body, Colors.white, _part(0.08, 0.58, _trace), 1 - fill);
    canvas.restore();

    final name = _part(0.62, 1, Curves.easeInOut);
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(0, 105, width * name, height))
      ..drawPath(_name, Paint()..color = Colors.white)
      ..restore();
  }

  /// The front ticket. The train, barcode and tear line are holes in it.
  void _ticket(Canvas canvas, double fill) {
    if (fill == 0) return;
    final cut = Paint()..blendMode = BlendMode.dstOut;
    canvas
      ..saveLayer(_body.getBounds(), Paint())
      ..drawPath(_body, Paint()..color = Colors.white.withValues(alpha: fill))
      ..drawPath(_tear, cut);

    final arrived = _part(0.45, 0.86, Curves.easeOutCubic);
    canvas
      ..save()
      ..translate(-85 * (1 - arrived), 0)
      ..drawPath(_train, cut)
      ..restore();

    final rail = _part(0.42, 0.7);
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(9, 60, 9 + 66 * rail, 70))
      ..drawPath(_rail, cut)
      ..restore();

    final barcode = _part(0.55, 0.85);
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(90, 30, 105, 30 + 42 * barcode))
      ..drawPath(_barcode, cut)
      ..restore()
      ..restore();
  }

  void _outline(
      Canvas canvas, Path path, Color color, double drawn, double opacity) {
    if (drawn == 0 || opacity == 0) return;
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: opacity);
    for (final line in path.computeMetrics()) {
      canvas.drawPath(line.extractPath(0, line.length * drawn), pen);
    }
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.time != time;
}
