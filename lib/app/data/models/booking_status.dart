/// What a booking from GET /bookings lets the customer do.
///
/// Anything the server has not confirmed as paid is not a ticket.
class BookingStatus {
  final String _status;
  final bool refundDue;
  final bool refunded;

  BookingStatus.of(Map<String, dynamic> booking)
      : _status = booking['status']?.toString() ?? '',
        refundDue = booking['paymentStatus'] == 'refund_due',
        refunded = booking['paymentStatus'] == 'refunded';

  bool get isPaid => _status == 'Paid';

  /// Unpaid, and its seat is still held.
  bool get isPending => _status == 'Pending';

  /// An expired booking can still be paid if nobody else took the seat. The server checks.
  bool get canPay => _status == 'Pending' || _status == 'Expired';

  String get label {
    if (isPaid) return 'Paid';
    if (refundDue) return 'Refund due';
    if (refunded) return 'Refunded';
    if (canPay) return _status == 'Expired' ? 'Expired' : 'Awaiting payment';
    return _status == 'Cancelled' ? 'Cancelled' : 'Not paid';
  }

  String get explanation {
    if (refundDue) {
      return 'We received your payment but this booking was cancelled. '
          'Please contact support for a refund.';
    }
    if (refunded) {
      return 'This booking was cancelled and your money has been sent back. '
          'Your bank may take a few days to show it.';
    }
    switch (_status) {
      case 'Pending':
        return 'Your seat is held for a few minutes. '
            'Complete payment to get your ticket.';
      case 'Expired':
        return 'Your seat is no longer held. '
            'You can still pay if nobody else has booked it.';
      case 'Cancelled':
        return 'This booking was cancelled.';
      default:
        return 'This booking has not been paid for.';
    }
  }
}
