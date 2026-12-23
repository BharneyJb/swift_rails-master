import '../../core/utils/formatters.dart';
import 'booking_status.dart';

/// A booking from GET /bookings, with its times read and its place in the
/// passenger's plans worked out.
class Trip {
  final Map<String, dynamic> data;
  final BookingStatus status;
  final DateTime? departure;
  final DateTime? arrival;
  final DateTime? _holdExpiresAt;

  Trip(this.data)
      : status = BookingStatus.of(data),
        departure = Fmt.parse(data['departureTime']),
        arrival = Fmt.parse(data['arrivalTime']),
        _holdExpiresAt = Fmt.parse(data['holdExpiresAt']);

  dynamic get id => data['id'];
  String get from => data['fromStation']?.toString() ?? 'Departure';
  String get to => data['toStation']?.toString() ?? 'Arrival';
  String get title => '${status.isPaid ? 'Ticket' : 'Booking'} #${id ?? '--'}';

  bool get hasDeparted => departure?.isBefore(DateTime.now()) ?? false;

  bool get hasArrived => arrival?.isBefore(DateTime.now()) ?? false;

  /// The train has left and it was paid for.
  bool get isCompleted => status.isPaid && hasDeparted;

  bool get canPay => status.canPay && !hasDeparted;
  bool get canCancel => status.isPending && !hasDeparted;

  /// Still something to travel on, or something to pay for.
  bool get isUpcoming => !hasDeparted && (status.isPaid || status.canPay);

  /// When an unpaid booking loses its seat, or null if it isn't holding one.
  DateTime? get heldUntil => status.isPending ? _holdExpiresAt : null;
}
