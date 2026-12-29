import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../config/theme/app_palette.dart';
import '../../../core/utils/formatters.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/app_empty_state.dart';
import '../../../widgets/conductor.dart';
import '../../../widgets/app_widgets.dart';
import '../controllers/booking_controller.dart';
import '../widgets/booking_summary.dart';
import 'payment_success_view.dart';

class PaymentView extends StatefulWidget {
  const PaymentView({super.key});

  @override
  State<PaymentView> createState() => _PaymentViewState();
}

class _PaymentViewState extends State<PaymentView> {
  final BookingController controller = Get.find();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Ready before the next screen opens
    precacheImage(const AssetImage(PaymentSuccessView.photo), context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Check and pay'),
        bottom: const BookingSteps(3),
      ),
      body: Obx(() {
        // Someone else booked it while this passenger was filling in the form
        if (!controller.hasAllSeats) {
          return AppEmptyState(
            mood: ConductorMood.sorry,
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
            BookingSummary(
              controller: controller,
              passenger: Column(
                children: [
                  _row(
                      context,
                      controller.extraSeats.isEmpty
                          ? 'Passenger'
                          : 'Passengers',
                      [
                        controller.passengerType.value,
                        ...controller.extraSeats.map(controller.typeOf),
                      ].join(', ')),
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
                          style: context.text.displaySmall
                              ?.copyWith(color: context.palette.brand)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppPanel(
              color: context.palette.successSoft,
              borderColor: context.palette.successSoft,
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.verified_user_rounded,
                      size: 22, color: context.palette.success),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Secure payment with Paystack',
                            style: context.text.titleSmall),
                        const SizedBox(height: 2),
                        Text(
                          'Your seat is held while you pay. Your ticket '
                          'appears as soon as the payment is confirmed.',
                          style: context.text.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      }),
      bottomNavigationBar: Obx(() => !controller.hasAllSeats
          ? const SizedBox.shrink()
          : ActionBar(
              child: BusyButton(
                icon: Icons.lock_rounded,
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
