import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import '../../../../views/utils/form_validators.dart';
import '../../../config/theme/app_palette.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/seat_model.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/app_widgets.dart';
import '../../../widgets/choice_tile.dart';
import '../controllers/booking_controller.dart';
import '../widgets/booking_summary.dart';

class PassengerDetailsView extends StatefulWidget {
  const PassengerDetailsView({super.key});

  @override
  State<PassengerDetailsView> createState() => _PassengerDetailsViewState();
}

class _PassengerDetailsViewState extends State<PassengerDetailsView> {
  final BookingController controller = Get.find();
  final _formKey = GlobalKey<FormState>();

  void _continue() {
    if (_formKey.currentState!.validate()) Get.toNamed(AppRoutes.PAYMENT);
  }

  /// Adult or child, for each person travelling with the booker.
  Widget _companion(BuildContext context, int number, SeatModel seat) =>
      Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Passenger $number · Seat ${seat.code}',
                style: context.text.titleMedium),
            const SizedBox(height: 8),
            Obx(() => Row(
                  children: [
                    for (final (index, type)
                        in const ['Adult', 'Child'].indexed) ...[
                      if (index > 0) const SizedBox(width: 12),
                      Expanded(
                        child: ChoiceTile(
                          title: type,
                          subtitle: Fmt.money(controller.priceFor(type)),
                          isSelected: controller.typeOf(seat) == type,
                          onTap: () => controller.extraTypes[seat.id] = type,
                        ),
                      ),
                    ],
                  ],
                )),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Who is travelling?'),
        bottom: const BookingSteps(2),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BookingSummary(controller: controller),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                      child: Text('Passenger', style: context.text.titleLarge)),
                  TextButton.icon(
                    onPressed: controller.useMyDetails,
                    icon: const Icon(Iconsax.user_tick, size: 18),
                    label: const Text('Use my details'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Obx(() => Row(
                    children: [
                      for (final (index, type)
                          in const ['Adult', 'Child'].indexed) ...[
                        if (index > 0) const SizedBox(width: 12),
                        Expanded(
                          child: ChoiceTile(
                            title: type,
                            subtitle: Fmt.money(controller.priceFor(type)),
                            isSelected: controller.passengerType.value == type,
                            onTap: () => controller.passengerType.value = type,
                          ),
                        ),
                      ],
                    ],
                  )),
              const SizedBox(height: 16),
              TextFormField(
                controller: controller.phoneController,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                  hintText: '08012345678',
                  prefixIcon: Icon(Iconsax.call),
                ),
                validator: FormValidators.phone,
                onChanged: (val) => controller.phone.value = val,
                autovalidateMode: AutovalidateMode.onUserInteraction,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: controller.emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  hintText: 'name@example.com',
                  prefixIcon: Icon(Iconsax.sms),
                ),
                validator: FormValidators.email,
                onChanged: (val) => controller.email.value = val,
                autovalidateMode: AutovalidateMode.onUserInteraction,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: controller.ninController,
                keyboardType: TextInputType.number,
                inputFormatters: [FormValidators.ninFormatter],
                maxLength: 11,
                decoration: const InputDecoration(
                  labelText: 'National Identification Number (NIN)',
                  hintText: '11-digit NIN',
                  prefixIcon: Icon(Iconsax.document_text),
                ),
                validator: FormValidators.nin,
                onChanged: (val) => controller.nin.value = val,
                autovalidateMode: AutovalidateMode.onUserInteraction,
              ),
              Obx(() => Column(
                    children: [
                      for (final (index, seat) in controller.extraSeats.indexed)
                        _companion(context, index + 2, seat),
                    ],
                  )),
            ],
          ),
        ),
      ),
      bottomNavigationBar: ActionBar(
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Total', style: context.text.bodySmall),
                  Obx(() => Text(Fmt.money(controller.totalPrice),
                      style: context.text.headlineSmall)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            ElevatedButton(onPressed: _continue, child: const Text('Continue')),
          ],
        ),
      ),
    );
  }
}
