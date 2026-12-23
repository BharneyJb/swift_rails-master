import 'package:flutter/material.dart';
import '../config/theme/app_palette.dart';
import '../core/utils/formatters.dart';

/// A trip drawn as a stretch of railway line: departure, journey time, arrival.
class RouteLine extends StatelessWidget {
  final String from;
  final String to;
  final DateTime? departure;
  final DateTime? arrival;

  const RouteLine({
    super.key,
    required this.from,
    required this.to,
    this.departure,
    this.arrival,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final timeStyle = context.text.headlineLarge
        ?.copyWith(fontWeight: FontWeight.w700, height: 1.1);
    // Already large, and both have to fit side by side on a small phone
    final timeScale =
        MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2);
    final duration = Fmt.duration(departure, arrival);

    return Column(
      children: [
        Row(
          children: [
            Text(Fmt.time(departure), style: timeStyle, textScaler: timeScale),
            const SizedBox(width: 8),
            LineStop(color: p.brand),
            Expanded(child: Container(height: 2, color: p.line)),
            LineStop(color: p.accent, filled: true),
            const SizedBox(width: 8),
            Text(Fmt.time(arrival), style: timeStyle, textScaler: timeScale),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(from,
                  style: context.text.titleSmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 2, 10, 0),
              child: Text(duration, style: context.text.labelMedium),
            ),
            Expanded(
              child: Text(to,
                  style: context.text.titleSmall,
                  textAlign: TextAlign.right,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ],
    );
  }
}

/// A station on the line.
class LineStop extends StatelessWidget {
  final Color color;
  final bool filled;
  const LineStop({super.key, required this.color, this.filled = false});

  @override
  Widget build(BuildContext context) => Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: filled ? color : null,
          border: Border.all(color: color, width: 3),
        ),
      );
}
