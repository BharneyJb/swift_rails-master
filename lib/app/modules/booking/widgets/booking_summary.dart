import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../config/theme/app_palette.dart';
import '../../../core/utils/formatters.dart';
import '../../../widgets/app_widgets.dart';
import '../../../widgets/route_line.dart';
import '../../../widgets/ticket_shape.dart';
import '../controllers/booking_controller.dart';

/// What is being booked. [passenger] goes below the tear line, if there is one.
class BookingSummary extends StatelessWidget {
  final BookingController controller;
  final Widget? passenger;
  const BookingSummary({super.key, required this.controller, this.passenger});

  @override
  Widget build(BuildContext context) => Obx(() => _build(context));

  Widget _build(BuildContext context) {
    final schedule = controller.selectedSchedule.value;
    final travelClass = controller.selectedTravelClass.value;
    final seat = controller.selectedSeat.value;
    final coach = controller.selectedCoach.value;
    if (schedule == null || travelClass == null || seat == null) {
      return const SizedBox.shrink();
    }

    final trip = Column(
      children: [
        Row(
          children: [
            Expanded(
                child: Text(schedule.trainName, style: context.text.bodySmall)),
            Text(Fmt.day(schedule.departureTime),
                style: context.text.labelMedium),
          ],
        ),
        const SizedBox(height: 12),
        RouteLine(
          from: schedule.from,
          to: schedule.to,
          departure: schedule.departureTime,
          arrival: schedule.arrivalTime,
        ),
        const Padding(
            padding: EdgeInsets.symmetric(vertical: 14), child: Divider()),
        Row(
          children: [
            _item(context, 'Class', travelClass.travelClass),
            _item(context, 'Coach', coach?.code ?? 'N/A'),
            _item(context, controller.extraSeats.isEmpty ? 'Seat' : 'Seats',
                controller.seatCodes),
          ],
        ),
      ],
    );
    final below = passenger;
    return below == null
        ? AppPanel(child: trip)
        : TicketShape(child: TicketHalves(top: trip, bottom: below));
  }

  Widget _item(BuildContext context, String label, String value) => Expanded(
        child: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: context.text.bodySmall),
                // Large text is made to fit, so that a word never breaks in two
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(value, style: context.text.titleMedium),
                ),
              ],
            )),
      );
}
