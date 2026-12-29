import 'dart:async';
import 'package:flutter/material.dart';
import '../config/theme/app_palette.dart';
import '../core/utils/formatters.dart';

/// How far along a trip is, worked out from the timetable and the clock. It is
/// not GPS: a late train looks the same as one on time.
class JourneyProgress extends StatefulWidget {
  final DateTime departure;
  final DateTime arrival;
  const JourneyProgress(
      {super.key, required this.departure, required this.arrival});

  @override
  State<JourneyProgress> createState() => _JourneyProgressState();
}

class _JourneyProgressState extends State<JourneyProgress> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
        const Duration(seconds: 30), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final total = widget.arrival.difference(widget.departure).inSeconds;
    final gone = now.difference(widget.departure).inSeconds;
    final done = total <= 0 ? 1.0 : (gone / total).clamp(0.0, 1.0);
    final text = now.isBefore(widget.departure)
        ? 'Leaves in ${Fmt.until(widget.departure)}'
        : now.isBefore(widget.arrival)
            ? 'On the way, arriving in ${Fmt.until(widget.arrival)}'
            : 'Arrived';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(text, style: context.text.titleSmall),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: done,
            minHeight: 8,
            color: context.palette.accent,
            backgroundColor: context.palette.surfaceAlt,
            semanticsLabel: text,
          ),
        ),
        const SizedBox(height: 4),
        Text('By the timetable', style: context.text.bodySmall),
      ],
    );
  }
}
