import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../config/theme/app_palette.dart';
import '../core/utils/formatters.dart';
import '../data/models/schedule_model.dart';
import '../routes/app_routes.dart';
import 'app_widgets.dart';
import 'route_line.dart';

/// A train that can be booked. Tapping it starts the booking.
class ScheduleCard extends StatelessWidget {
  final ScheduleModel schedule;

  /// Cheapest adult fare, when it is known.
  final double? fromPrice;

  /// Set on the quickest of the trains it is listed with.
  final bool isFastest;

  const ScheduleCard({
    super.key,
    required this.schedule,
    this.fromPrice,
    this.isFastest = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final seats = schedule.availableSeats;
    final isFull = seats == 0;
    final isLow = seats != null && seats <= 10;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppPanel(
        onTap: isFull
            ? null
            : () => Get.toNamed(AppRoutes.CLASS_SELECTION, arguments: schedule),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    schedule.trainName,
                    style: context.text.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(Fmt.day(schedule.departureTime),
                    style: context.text.labelMedium?.copyWith(color: p.ink)),
              ],
            ),
            const SizedBox(height: 12),
            RouteLine(
              from: schedule.from,
              to: schedule.to,
              departure: schedule.departureTime,
              arrival: schedule.arrivalTime,
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              // Goes onto two lines when large text doesn't fit on one
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                runSpacing: 8,
                children: [
                  if (seats == null)
                    isFastest
                        ? const StatusPill('Fastest')
                        : const SizedBox.shrink()
                  else
                    StatusPill(
                      isFull
                          ? 'Fully booked'
                          : '$seats seat${seats == 1 ? '' : 's'} left',
                      tone: isFull
                          ? PillTone.neutral
                          : isLow
                              ? PillTone.warning
                              : PillTone.success,
                    ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (fromPrice != null) ...[
                        Text('from ', style: context.text.bodySmall),
                        Text(Fmt.money(fromPrice!),
                            style: context.text.titleMedium),
                        const SizedBox(width: 6),
                      ],
                      if (!isFull)
                        Icon(Icons.arrow_forward_rounded,
                            size: 20, color: p.brand),
                    ],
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
