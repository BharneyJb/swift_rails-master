import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../config/theme/app_palette.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/trip.dart';
import '../../../widgets/app_snack.dart';
import '../../../widgets/app_widgets.dart';
import '../../../widgets/route_line.dart';
import '../../search/controllers/search_controller.dart';
import '../controllers/tickets_controller.dart';
import '../widgets/trip_card.dart';

class TicketDetailsView extends StatelessWidget {
  final Map<String, dynamic>? ticket;

  const TicketDetailsView({
    super.key,
    this.ticket,
  });

  @override
  Widget build(BuildContext context) {
    final trip =
        Trip(ticket ?? (Get.arguments as Map<String, dynamic>?) ?? {});
    final status = trip.status;
    final data = trip.data;
    final p = context.palette;

    return Scaffold(
      appBar: AppBar(
        title: Text(status.isPaid ? 'Your ticket' : 'Booking details'),
        actions: [
          IconButton(
            tooltip: 'Copy trip details',
            icon: const Icon(Icons.copy_rounded),
            onPressed: () => _copy(trip),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Column(
          children: [
            Material(
              color: p.surface,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: p.line),
              ),
              child: _TicketHalves(
                top: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                            child: Text(trip.title,
                                style: context.text.titleMedium)),
                        StatusPill(TripCard.labelFor(trip),
                            tone: TripCard.toneFor(trip)),
                      ],
                    ),
                    const SizedBox(height: 18),
                    RouteLine(
                      from: trip.from,
                      to: trip.to,
                      departure: trip.departure,
                      arrival: trip.arrival,
                    ),
                    const SizedBox(height: 18),
                    _row(context, 'Date', Fmt.day(trip.departure)),
                    _row(
                        context,
                        'Train',
                        (data['trainNumber'] ?? data['trainName'] ?? 'Train')
                            .toString()),
                    _row(context, 'Class',
                        data['travelClass']?.toString() ?? 'Standard'),
                    _row(context, 'Seat',
                        data['seats']?.toString() ?? 'Unassigned'),
                    _row(context, 'Passenger',
                        data['passengerTypes']?.toString() ?? 'Adult'),
                    _row(
                      context,
                      // A cancelled booking has nothing left to pay
                      status.isPaid || status.refundDue
                          ? 'Amount Paid'
                          : trip.canPay
                              ? 'Amount Due'
                              : 'Amount',
                      Fmt.money(
                          double.tryParse('${data['totalAmount']}') ?? 0),
                    ),
                  ],
                ),
                // Only a paid booking is a ticket
                bottom: status.isPaid
                    ? _qr(context, trip)
                    : _UnpaidNotice(trip: trip),
              ),
            ),
            if (trip.hasDeparted) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () =>
                      TrainSearchController.openRoute(trip.from, trip.to),
                  icon: const Icon(Icons.replay_rounded),
                  label: const Text('Book this route again'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _copy(Trip trip) {
    Clipboard.setData(ClipboardData(
      text: 'Swift Rails ${trip.title}\n'
          '${trip.from} to ${trip.to}\n'
          '${Fmt.date(trip.departure)}, '
          '${Fmt.time(trip.departure)} to ${Fmt.time(trip.arrival)}\n'
          'Train ${trip.data['trainNumber'] ?? trip.data['trainName'] ?? ''}, '
          'seat ${trip.data['seats'] ?? 'not assigned'}\n'
          'Status: ${trip.status.label}',
    ));
    AppSnack.success('Copied', 'Trip details are ready to paste.');
  }

  Widget _qr(BuildContext context, Trip trip) {
    return Column(
      children: [
        // Always dark on white, because scanners need it in dark mode too
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: Opacity(
            opacity: trip.hasDeparted ? 0.3 : 1,
            child: QrImageView(
              data: 'BOOKING-${trip.id}',
              version: QrVersions.auto,
              size: 190,
              padding: EdgeInsets.zero,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          trip.hasDeparted
              ? 'This train has left'
              : 'Scan this QR code at the station',
          style: context.text.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _row(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label: ', style: context.text.bodySmall),
          Expanded(
            child: Text(value,
                style: context.text.labelLarge, textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }
}

class _UnpaidNotice extends StatelessWidget {
  final Trip trip;
  const _UnpaidNotice({required this.trip});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final id = trip.id;
    final heldUntil = trip.heldUntil;
    final isHeld = heldUntil != null && heldUntil.isAfter(DateTime.now());
    final missed = trip.status.canPay && trip.hasDeparted;

    return Column(
      children: [
        if (isHeld)
          Countdown(
            until: heldUntil,
            builder: (context, left) => Column(
              children: [
                Text(left,
                    style: context.text.displayMedium
                        ?.copyWith(color: p.accentInk)),
                Text('left to pay before your seat is released',
                    style: context.text.bodySmall,
                    textAlign: TextAlign.center),
              ],
            ),
          )
        else
          Text(
            missed
                ? 'This train left before the booking was paid for.'
                : trip.status.explanation,
            style: context.text.bodyMedium?.copyWith(color: p.muted),
            textAlign: TextAlign.center,
          ),
        if (trip.canPay && id is int) ...[
          const SizedBox(height: 18),
          Obx(() {
            final controller = Get.find<TicketsController>();
            return BusyButton(
              label: 'Complete Payment',
              busy: controller.isPaying.value,
              onPressed: controller.isCancelling.value
                  ? null
                  : () => controller.completePayment(id),
            );
          }),
        ],
        if (trip.canCancel && id is int) ...[
          const SizedBox(height: 6),
          Obx(() {
            final controller = Get.find<TicketsController>();
            return TextButton(
              onPressed:
                  controller.isPaying.value || controller.isCancelling.value
                      ? null
                      : () => _cancel(context, id),
              style: TextButton.styleFrom(foregroundColor: p.danger),
              child: Text(controller.isCancelling.value
                  ? 'Cancelling...'
                  : 'Cancel booking'),
            );
          }),
        ],
      ],
    );
  }

  Future<void> _cancel(BuildContext context, int id) async {
    final confirmed = await confirmAction(
      context,
      title: 'Cancel this booking?',
      message: 'Your seat will be released and someone else can book it.',
      confirmLabel: 'Cancel booking',
      cancelLabel: 'Keep it',
    );
    if (!confirmed) return;
    final cancelled = await Get.find<TicketsController>().cancelBooking(id);
    if (cancelled && context.mounted) Navigator.of(context).pop();
  }
}

/// The two parts of a ticket, with a dashed tear line between them.
class _TicketHalves extends StatelessWidget {
  final Widget top;
  final Widget bottom;
  const _TicketHalves({required this.top, required this.bottom});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      children: [
        Padding(padding: const EdgeInsets.fromLTRB(20, 20, 20, 16), child: top),
        SizedBox(
          height: 24,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: CustomPaint(
                    size: const Size(double.infinity, 2),
                    painter: _DashPainter(p.line)),
              ),
              for (final side in [-1.0, 1.0])
                Align(
                  alignment: Alignment(side, 0),
                  child: Transform.translate(
                    offset: Offset(side * 12, 0),
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: p.background,
                        shape: BoxShape.circle,
                        border: Border.all(color: p.line),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 22), child: bottom),
      ],
    );
  }
}

class _DashPainter extends CustomPainter {
  final Color color;
  const _DashPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2;
    for (double x = 0; x < size.width; x += 10) {
      canvas.drawLine(Offset(x, size.height / 2),
          Offset(x + 5, size.height / 2), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}
