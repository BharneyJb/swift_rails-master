import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../config/theme/app_palette.dart';
import '../../../data/models/trip.dart';
import '../../../widgets/app_empty_state.dart';
import '../../../widgets/app_widgets.dart';
import '../../tickets/controllers/tickets_controller.dart';
import '../../tickets/views/ticket_details_view.dart';
import '../../tickets/widgets/trip_card.dart';

/// Trips that were paid for and taken, by month.
class TripHistoryView extends GetView<TicketsController> {
  const TripHistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Trip history')),
      body: Obx(() {
        final trips = controller.completed;
        if (controller.isLoading.value && trips.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: SkeletonCards(height: 168),
          );
        }
        if (controller.hasError.value && trips.isEmpty) {
          return AppEmptyState(
            icon: Icons.wifi_off_rounded,
            iconColor: context.palette.danger,
            title: 'Your trips didn\'t load',
            subtitle: 'Check your connection and try again.',
            buttonLabel: 'Try again',
            onButtonTap: controller.fetchTickets,
          );
        }
        if (trips.isEmpty) {
          return const AppEmptyState(
            icon: Icons.history_rounded,
            title: 'No trips yet',
            subtitle: 'After you travel, your trips are listed here.',
          );
        }

        String month(Trip trip) =>
            DateFormat('MMMM yyyy').format(trip.departure!);
        return RefreshIndicator(
          onRefresh: controller.fetchTickets,
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
            itemCount: trips.length,
            itemBuilder: (context, index) {
              final trip = trips[index];
              final startsMonth =
                  index == 0 || month(trips[index - 1]) != month(trip);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (startsMonth)
                    Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 10),
                      child: Text(month(trip), style: context.text.titleMedium),
                    ),
                  TripCard(
                    trip: trip,
                    onTap: () =>
                        Get.to(() => TicketDetailsView(ticket: trip.data)),
                  ),
                ],
              );
            },
          ),
        );
      }),
    );
  }
}
