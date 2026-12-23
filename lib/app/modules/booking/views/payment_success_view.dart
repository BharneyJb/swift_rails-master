import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../config/theme/app_palette.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/paid_trip.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/app_widgets.dart';
import '../../../widgets/confetti.dart';
import '../../../widgets/route_line.dart';
import '../../../widgets/ticket_shape.dart';
import '../../main/controllers/main_controller.dart';

/// Expects a [PaidTrip] as the route argument.
class PaymentSuccessView extends StatelessWidget {
  const PaymentSuccessView({super.key});

  static const photo = 'assets/images/window_seat.webp';
  static const _photoHeight = 210.0;

  /// How far the ticket sits over the photo.
  static const _overlap = 36.0;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    // Not Get.arguments, which changes as soon as the next screen opens
    final trip = switch (ModalRoute.of(context)?.settings.arguments) {
      final PaidTrip trip => trip,
      _ => const PaidTrip(bookingId: 'N/A'),
    };
    final top = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light
          .copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        body: Confetti(
          child: SingleChildScrollView(
            child: Stack(
              children: [
                Container(
                  height: top + _photoHeight,
                  width: double.infinity,
                  color: p.hero,
                  child: Image.asset(
                    photo,
                    fit: BoxFit.cover,
                    alignment: const Alignment(-0.3, -0.5),
                    excludeFromSemantics: true,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                      20, top + _photoHeight - _overlap, 20, 24),
                  child: TicketShape(
                    child: TicketHalves(
                      top: _confirmation(context, p),
                      bottom: _trip(context, p, trip),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: ActionBar(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Get.offAllNamed(AppRoutes.MAIN,
                      arguments: MainController.ticketsTab),
                  child: const Text('View Ticket'),
                ),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () => Get.offAllNamed(AppRoutes.MAIN),
                child: const Text('Back to Home'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _confirmation(BuildContext context, AppPalette p) => Column(
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.6, end: 1),
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutBack,
            builder: (_, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: Container(
              width: 64,
              height: 64,
              decoration:
                  BoxDecoration(color: p.successSoft, shape: BoxShape.circle),
              child: Icon(Icons.check_rounded, size: 36, color: p.success),
            ),
          ),
          const SizedBox(height: 14),
          Text('Payment Successful!',
              style: context.text.headlineLarge, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(
            'Your seat is booked. Show the QR code on your ticket at the '
            'station.',
            style: context.text.bodyMedium?.copyWith(color: p.muted),
            textAlign: TextAlign.center,
          ),
        ],
      );

  Widget _trip(BuildContext context, AppPalette p, PaidTrip trip) => Column(
        children: [
          if (trip.hasRoute) ...[
            RouteLine(
              from: trip.from!,
              to: trip.to!,
              departure: trip.departure,
              arrival: trip.arrival,
            ),
            const SizedBox(height: 20),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _item(context, 'Ticket number', trip.bookingId, color: p.brand),
              if (trip.hasRoute)
                _item(context, 'Date', Fmt.day(trip.departure)),
              if (trip.seat != null) _item(context, 'Seat', trip.seat!),
            ],
          ),
        ],
      );

  Widget _item(BuildContext context, String label, String value,
          {Color? color}) =>
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: context.text.bodySmall),
            Text(value, style: context.text.titleLarge?.copyWith(color: color)),
          ],
        ),
      );
}
