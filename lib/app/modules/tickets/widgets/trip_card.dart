import 'package:flutter/material.dart';
import '../../../config/theme/app_palette.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/trip.dart';
import '../../../widgets/app_widgets.dart';
import '../../../widgets/route_line.dart';

/// One booking in a list of tickets or past trips.
class TripCard extends StatelessWidget {
  final Trip trip;
  final VoidCallback onTap;
  const TripCard({super.key, required this.trip, required this.onTap});

  static PillTone toneFor(Trip trip) {
    if (trip.status.isPaid) {
      return trip.hasDeparted ? PillTone.neutral : PillTone.success;
    }
    if (trip.status.refundDue) return PillTone.danger;
    return trip.canPay ? PillTone.warning : PillTone.neutral;
  }

  static String labelFor(Trip trip) =>
      trip.isCompleted ? 'Travelled' : trip.status.label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppPanel(
        onTap: onTap,
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                    child: Text(trip.title, style: context.text.titleSmall)),
                StatusPill(labelFor(trip), tone: toneFor(trip)),
              ],
            ),
            const SizedBox(height: 14),
            RouteLine(
              from: trip.from,
              to: trip.to,
              departure: trip.departure,
              arrival: trip.arrival,
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(Fmt.day(trip.departure), style: context.text.bodySmall),
                Flexible(
                  child: Text('Seat: ${trip.data['seats'] ?? 'Unassigned'}',
                      style: context.text.bodySmall,
                      overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
