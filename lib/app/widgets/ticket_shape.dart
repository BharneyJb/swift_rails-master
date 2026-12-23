import 'package:flutter/material.dart';
import '../config/theme/app_palette.dart';

/// The card a ticket is printed on.
class TicketShape extends StatelessWidget {
  final Widget child;
  const TicketShape({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: p.line),
      ),
      child: child,
    );
  }
}

/// The two parts of a ticket, with a dashed tear line between them.
class TicketHalves extends StatelessWidget {
  final Widget top;
  final Widget bottom;
  const TicketHalves({super.key, required this.top, required this.bottom});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      children: [
        Padding(padding: const EdgeInsets.fromLTRB(20, 20, 20, 16), child: top),
        SizedBox(
          height: 24,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: CustomPaint(
                    size: const Size(double.infinity, 2),
                    painter: _DashPainter(p.line)),
              ),
              for (final side in [-1.0, 1.0])
                Align(
                  alignment: Alignment(side, 0),
                  child: Transform.translate(
                    offset: Offset(side * 12, 0),
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: p.background,
                        shape: BoxShape.circle,
                        border: Border.all(color: p.line),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 22), child: bottom),
      ],
    );
  }
}

class _DashPainter extends CustomPainter {
  final Color color;
  const _DashPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2;
    for (double x = 0; x < size.width; x += 10) {
      canvas.drawLine(
          Offset(x, size.height / 2), Offset(x + 5, size.height / 2), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}
