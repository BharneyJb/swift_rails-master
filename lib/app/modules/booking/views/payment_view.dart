import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../config/theme/app_palette.dart';
import '../../../core/utils/formatters.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/app_empty_state.dart';
import '../../../widgets/app_widgets.dart';
import '../controllers/booking_controller.dart';
import '../widgets/booking_summary.dart';

class PaymentView extends GetView<BookingController> {
  const PaymentView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Check and pay'),
        bottom: const BookingSteps(3),
      ),
      body: Obx(() {
        // Someone else booked it while this passenger was filling in the form
        if (controller.selectedSeat.value == null) {
          return AppEmptyState(
            icon: Icons.event_seat_rounded,
            title: 'That seat has gone',
            subtitle: 'Your details are saved. Pick another seat to carry on.',
            buttonLabel: 'Choose another seat',
            buttonIcon: const Icon(Icons.event_seat_rounded),
            onButtonTap: () => Get.until((route) =>
                route.settings.name == AppRoutes.SEAT_SELECTION ||
                route.isFirst),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            BookingSummary(controller: controller),
            const SizedBox(height: 12),
            AppPanel(
              child: Column(
                children: [
                  _row(context, 'Passenger', controller.passengerType.value),
                  _row(context, 'Phone', controller.phone.value),
                  _row(context, 'Email', controller.email.value),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Divider(),
                  ),
                  Row(
                    children: [
                      Expanded(
                          child:
                              Text('Total', style: context.text.titleMedium)),
                      Text(Fmt.money(controller.totalPrice),
                          style: context.text.headlineMedium),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lock_outline_rounded,
                    size: 20, color: context.palette.muted),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Payment opens in Paystack\'s secure window. Your seat is '
                    'held while you pay, and your ticket appears as soon as '
                    'the payment is confirmed.',
                    style: context.text.bodySmall,
                  ),
                ),
              ],
            ),
          ],
        );
      }),
      bottomNavigationBar: Obx(() => controller.selectedSeat.value == null
          ? const SizedBox.shrink()
          : ActionBar(
              child: BusyButton(
                label: 'Pay ${Fmt.money(controller.totalPrice)}',
                busy: controller.isLoading.value,
                onPressed: controller.startPayment,
              ),
            )),
    );
  }

  Widget _row(BuildContext context, String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Text(label, style: context.text.bodySmall),
            const SizedBox(width: 16),
            Expanded(
              child: Text(value,
                  style: context.text.labelLarge,
                  textAlign: TextAlign.right,
                  overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      );
}
