import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import '../../../config/theme/app_palette.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/trip.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/app_empty_state.dart';
import '../../../widgets/conductor.dart';
import '../../../widgets/app_widgets.dart';
import '../../../widgets/route_line.dart';
import '../../../widgets/schedule_card.dart';
import '../../../widgets/train_backdrop.dart';
import '../../main/controllers/main_controller.dart';
import '../../search/controllers/search_controller.dart';
import '../../search/widgets/search_form.dart';
import '../../tickets/controllers/tickets_controller.dart';
import '../../tickets/views/ticket_details_view.dart';
import '../controllers/home_controller.dart';

class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  /// Trains listed before "Show all" is tapped.
  static const _shortList = 3;

  /// How long before a departure the Conductor speaks up.
  static const _nearlyHere = Duration(hours: 2);

  TicketsController get _tickets => Get.find<TicketsController>();
  TrainSearchController get _search => Get.find<TrainSearchController>();

  void _openTab(int tab, String fallbackRoute) {
    if (Get.isRegistered<MainController>()) {
      Get.find<MainController>().changePage(tab);
    } else {
      Get.toNamed(fallbackRoute);
    }
  }

  void _runSearch() {
    if (_search.fromStation.value != null && _search.toStation.value != null) {
      _openTab(MainController.searchTab, AppRoutes.SEARCH);
    }
    _search.searchTrains();
  }

  @override
  Widget build(BuildContext context) {
    // White status bar icons over the purple header
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light
          .copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        body: RefreshIndicator(
          onRefresh: controller.refreshData,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Stack(
                children: [
                  _Hero(
                      controller: controller,
                      onProfile: () {
                        _openTab(MainController.profileTab, AppRoutes.PROFILE);
                      }),
                  Padding(
                    padding:
                        EdgeInsets.fromLTRB(20, _Hero.formTop(context), 20, 0),
                    child: SearchForm(onSearch: _runSearch),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Obx(() => _yourTrips(context)),
                    Text('Leaving soon', style: context.text.titleLarge),
                    const SizedBox(height: 12),
                    _TrainList(
                        controller: controller,
                        search: _search,
                        shortList: _shortList),
                    Obx(() => _routes(context)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The booking to pay for and the next train, when there are any.
  Widget _yourTrips(BuildContext context) {
    final unpaid = _tickets.awaitingPayment;
    final next = _tickets.nextTrip;
    final current = _tickets.currentTrip;
    final isNear = next != null &&
        next.departure!.difference(DateTime.now()) < _nearlyHere;
    return Column(
      children: [
        if (current != null) ...[
          ConductorNote(
            mood:
                current.hasArrived ? ConductorMood.happy : ConductorMood.hello,
            title: current.hasArrived
                ? 'Welcome to ${current.to}'
                : 'You\'re on your way to ${current.to}',
            message: current.hasArrived
                ? 'Thank you for travelling with SwyftRails.'
                : 'Sit back and enjoy the view. You are due in at '
                    '${Fmt.time(current.arrival)}.',
            onTap: () => _openTrip(context, current),
          ),
          const SizedBox(height: 12),
        ],
        if (unpaid != null) ...[
          _UnpaidBanner(
            trip: unpaid,
            onTap: () => _openTrip(context, unpaid),
            onExpired: _tickets.fetchTickets,
          ),
          const SizedBox(height: 12),
        ],
        if (isNear) ...[
          ConductorNote(
            mood: ConductorMood.hello,
            title: 'Your train is nearly here',
            message: 'It leaves ${next.from} at ${Fmt.time(next.departure)}. '
                'Have your ticket ready.',
            onTap: () => _openTrip(context, next),
          ),
          const SizedBox(height: 12),
        ],
        if (next != null) ...[
          _NextTrip(trip: next, onTap: () => _openTrip(context, next)),
          const SizedBox(height: 12),
        ],
        if (unpaid != null || next != null || current != null)
          const SizedBox(height: 12),
      ],
    );
  }

  void _openTrip(BuildContext context, Trip trip) {
    Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => TicketDetailsView(ticket: trip.data)));
  }

  Widget _routes(BuildContext context) {
    final p = context.palette;
    if (controller.routes.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Text('Routes', style: context.text.titleLarge),
        const SizedBox(height: 12),
        AppPanel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final (index, route) in controller.routes.indexed) ...[
                if (index > 0) const Divider(indent: 18, endIndent: 18),
                ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                  title: Text('${route.from} → ${route.to}',
                      style: context.text.titleMedium),
                  subtitle: Text(
                      '${route.trains} train${route.trains == 1 ? '' : 's'} · '
                      'next ${Fmt.day(route.nextDeparture)}, '
                      '${Fmt.time(route.nextDeparture)}'),
                  trailing: Icon(Icons.arrow_forward_rounded,
                      size: 20, color: p.brand),
                  onTap: () {
                    _openTab(MainController.searchTab, AppRoutes.SEARCH);
                    _search.searchByCriteria(
                      fromName: route.from,
                      toName: route.to,
                      date: route.nextDeparture,
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// The purple block behind the top of the page, with the train at dusk.
class _Hero extends StatelessWidget {
  final HomeController controller;
  final VoidCallback onProfile;
  const _Hero({required this.controller, required this.onProfile});

  static String _greeting(String? name) {
    final hour = DateTime.now().hour;
    final hello = hour < 12
        ? 'Good morning'
        : hour < 17
            ? 'Good afternoon'
            : 'Good evening';
    return name == null || name.isEmpty ? hello : '$hello, $name';
  }

  /// Where the search form starts, measured from the top of the screen.
  static double formTop(BuildContext context) =>
      MediaQuery.paddingOf(context).top +
      94 +
      MediaQuery.textScalerOf(context).scale(64);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final top = MediaQuery.paddingOf(context).top;
    return Container(
      height: formTop(context) + 96,
      decoration: BoxDecoration(
        color: p.hero,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Ends a little below the top of the search form, which covers the rest
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: formTop(context) + 48,
            child: const TrainBackdrop(),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, top + 14, 12, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Conductor(ConductorMood.hello, size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      // Shrinks instead of cutting a long name short
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Obx(() => Text(
                              _greeting(controller.currentUser.value?.firstName
                                  .trim()),
                              style: context.text.titleMedium
                                  ?.copyWith(color: Colors.white),
                            )),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Notifications',
                      onPressed: () => Get.toNamed(AppRoutes.NOTIFICATIONS),
                      icon:
                          const Icon(Iconsax.notification, color: Colors.white),
                    ),
                    Semantics(
                      button: true,
                      label: 'Your profile',
                      excludeSemantics: true,
                      child: InkResponse(
                        onTap: onProfile,
                        radius: 28,
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: CircleAvatar(
                            radius: 18,
                            backgroundColor: p.accent,
                            child: Obx(() => Text(
                                  controller.currentUser.value?.initial ?? 'G',
                                  style: context.text.titleMedium?.copyWith(
                                      color: const Color(0xFF2B1600)),
                                )),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: MediaQuery.textScalerOf(context).scale(64),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.topLeft,
                    child: Text(
                      'Where are\nyou going?',
                      style: context.text.displaySmall
                          ?.copyWith(color: Colors.white, height: 1.15),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UnpaidBanner extends StatelessWidget {
  final Trip trip;
  final VoidCallback onTap;
  final VoidCallback onExpired;
  const _UnpaidBanner(
      {required this.trip, required this.onTap, required this.onExpired});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AppPanel(
      onTap: onTap,
      color: p.accentSoft,
      borderColor: p.accentSoft,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Row(
        children: [
          Icon(Icons.timer_outlined, color: p.accentInk),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Finish paying', style: context.text.titleMedium),
                Countdown(
                  until: trip.heldUntil!,
                  onDone: onExpired,
                  builder: (context, left) => Text(
                    'Your seat to ${trip.to} is held for $left',
                    style: context.text.bodySmall?.copyWith(color: p.accentInk),
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.arrow_forward_rounded, color: p.accentInk),
        ],
      ),
    );
  }
}

class _NextTrip extends StatelessWidget {
  final Trip trip;
  final VoidCallback onTap;
  const _NextTrip({required this.trip, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppPanel(
      onTap: onTap,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                  child:
                      Text('Your next trip', style: context.text.titleMedium)),
              StatusPill('Leaves in ${Fmt.until(trip.departure!)}'),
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
            children: [
              Expanded(
                child: Text(
                  '${Fmt.day(trip.departure)} · Seat ${trip.data['seats'] ?? 'not assigned'}',
                  style: context.text.bodySmall,
                ),
              ),
              Icon(Icons.qr_code_rounded,
                  size: 20, color: context.palette.brand),
              const SizedBox(width: 6),
              Text('Show ticket',
                  style: context.text.labelLarge
                      ?.copyWith(color: context.palette.brand)),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrainList extends StatefulWidget {
  final HomeController controller;
  final TrainSearchController search;
  final int shortList;
  const _TrainList(
      {required this.controller,
      required this.search,
      required this.shortList});

  @override
  State<_TrainList> createState() => _TrainListState();
}

class _TrainListState extends State<_TrainList> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final trains = widget.controller.upcomingSchedules;
      if (widget.controller.isLoading.value && trains.isEmpty) {
        return const SkeletonCards(count: 2, height: 168);
      }
      if (widget.controller.hasError.value) {
        return AppEmptyState(
          mood: ConductorMood.sorry,
          title: 'Trains didn\'t load',
          subtitle: 'Check your connection and try again.',
          buttonLabel: 'Try again',
          onButtonTap: widget.controller.refreshData,
        );
      }
      if (trains.isEmpty) {
        return const AppEmptyState(
          mood: ConductorMood.hello,
          title: 'No trains to book right now',
          subtitle: 'New trains show up here as soon as they are added.',
        );
      }

      final shown = _showAll ? trains : trains.take(widget.shortList);
      return Column(
        children: [
          for (final train in shown)
            ScheduleCard(
                schedule: train, fromPrice: widget.search.lowestFare.value),
          if (trains.length > widget.shortList)
            TextButton(
              onPressed: () => setState(() => _showAll = !_showAll),
              child: Text(
                  _showAll ? 'Show fewer' : 'Show all ${trains.length} trains'),
            ),
        ],
      );
    });
  }
}
