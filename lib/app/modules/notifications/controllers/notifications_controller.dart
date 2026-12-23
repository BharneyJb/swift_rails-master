import 'package:get/get.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/trip.dart';
import '../../tickets/controllers/tickets_controller.dart';

enum NoticeKind { payment, departure, arrival, refund }

class Notice {
  final NoticeKind kind;
  final String title;
  final String message;
  final Trip trip;
  const Notice(this.kind, this.title, this.message, this.trip);
}

/// Works out what the passenger needs to know from their own bookings. The
/// server has no notifications of its own.
class NotificationsController extends GetxController {
  final TicketsController tickets = Get.find();

  static const _soon = Duration(hours: 24);

  // Not onInit, which runs while the screen is being built
  @override
  void onReady() {
    super.onReady();
    tickets.fetchTickets();
  }

  List<Notice> get notices {
    final now = DateTime.now();
    final trips = tickets.trips;
    return [
      for (final trip in trips)
        if (trip.canPay && (trip.heldUntil?.isAfter(now) ?? false))
          Notice(
            NoticeKind.payment,
            'Finish paying for your trip to ${trip.to}',
            'Your seat is held for ${Fmt.until(trip.heldUntil!)}.',
            trip,
          ),
      for (final trip in trips)
        if (trip.status.isPaid &&
            !trip.hasDeparted &&
            trip.departure != null &&
            trip.departure!.difference(now) < _soon)
          Notice(
            NoticeKind.departure,
            'Your train to ${trip.to} leaves in ${Fmt.until(trip.departure!)}',
            '${Fmt.day(trip.departure)} at ${Fmt.time(trip.departure)} '
                'from ${trip.from}.',
            trip,
          ),
      if (tickets.currentTrip case final trip? when trip.hasArrived)
        Notice(
          NoticeKind.arrival,
          'Welcome to ${trip.to}',
          'Thank you for travelling with SwyftRails.',
          trip,
        ),
      for (final trip in trips)
        if (trip.status.refundDue)
          Notice(
            NoticeKind.refund,
            'Refund due for booking #${trip.id}',
            trip.status.explanation,
            trip,
          ),
    ];
  }
}
