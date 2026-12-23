import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../config/theme/app_palette.dart';
import '../../../core/utils/formatters.dart';
import '../../../widgets/app_widgets.dart';
import '../../../widgets/route_line.dart';
import '../controllers/booking_controller.dart';

/// What is being booked.
class BookingSummary extends StatelessWidget {
  final BookingController controller;
  const BookingSummary({super.key, required this.controller});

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

    return AppPanel(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                  child:
                      Text(schedule.trainName, style: context.text.bodySmall)),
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
              _item(context, 'Seat', seat.code),
            ],
          ),
        ],
      ),
    );
  }

  Widget _item(BuildContext context, String label, String value) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: context.text.bodySmall),
            Text(value, style: context.text.titleMedium),
          ],
        ),
      );
}
