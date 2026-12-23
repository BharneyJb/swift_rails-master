/// What the payment success screen shows. Only the booking number is always known.
class PaidTrip {
  final String bookingId;
  final String? from;
  final String? to;
  final DateTime? departure;
  final DateTime? arrival;
  final String? seat;

  const PaidTrip({
    required this.bookingId,
    this.from,
    this.to,
    this.departure,
    this.arrival,
    this.seat,
  });

  bool get hasRoute => (from ?? '').isNotEmpty && (to ?? '').isNotEmpty;
}
