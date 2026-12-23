import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import '../../../config/theme/app_palette.dart';
import '../../../data/models/trip.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/app_empty_state.dart';
import '../../../widgets/app_widgets.dart';
import '../../main/controllers/main_controller.dart';
import '../controllers/tickets_controller.dart';
import '../widgets/trip_card.dart';
import 'ticket_details_view.dart';

class MyTicketsView extends StatefulWidget {
  const MyTicketsView({super.key});

  @override
  State<MyTicketsView> createState() => _MyTicketsViewState();
}

class _MyTicketsViewState extends State<MyTicketsView> {
  final TicketsController controller = Get.find();
  bool _showPast = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: const Text('My tickets'),
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: false, label: Text('Upcoming')),
                  ButtonSegment(value: true, label: Text('Past')),
                ],
                selected: {_showPast},
                onSelectionChanged: (choice) =>
                    setState(() => _showPast = choice.first),
              ),
            ),
          ),
          Expanded(child: Obx(() => _body(context))),
        ],
      ),
    );
  }

  Widget _body(BuildContext context) {
    final trips = _showPast ? controller.past : controller.upcoming;
    final hasTickets = controller.tickets.isNotEmpty;

    if (controller.isLoading.value && !hasTickets) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 20),
        child: SkeletonCards(height: 168),
      );
    }

    if (controller.hasError.value && !hasTickets) {
      return AppEmptyState(
        icon: Icons.wifi_off_rounded,
        iconColor: context.palette.danger,
        title: "Couldn't connect to Swift Rails",
        subtitle: 'Check your connection and try again.',
        buttonLabel: 'Try again',
        onButtonTap: controller.fetchTickets,
      );
    }

    return RefreshIndicator(
      onRefresh: controller.fetchTickets,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          if (controller.hasError.value)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Couldn\'t refresh. These are the tickets from before.',
                style: context.text.bodySmall
                    ?.copyWith(color: context.palette.danger),
              ),
            ),
          if (trips.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 48),
              child: _showPast
                  ? const AppEmptyState(
                      icon: Icons.history_rounded,
                      title: 'No past trips',
                      subtitle: 'Trips you have taken show up here.',
                    )
                  : AppEmptyState(
                      icon: Iconsax.ticket,
                      title: 'No upcoming trips',
                      subtitle: 'Book a train and your ticket will be here.',
                      buttonLabel: 'Find a train',
                      buttonIcon: const Icon(Icons.train_rounded),
                      onButtonTap: _findTrain,
                    ),
            ),
          for (final trip in trips)
            TripCard(trip: trip, onTap: () => _open(trip)),
        ],
      ),
    );
  }

  void _findTrain() {
    if (Get.isRegistered<MainController>()) {
      Get.find<MainController>().changePage(MainController.searchTab);
    } else {
      Get.toNamed(AppRoutes.SEARCH_TRAINS);
    }
  }

  void _open(Trip trip) {
    Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => TicketDetailsView(ticket: trip.data)));
  }
}
