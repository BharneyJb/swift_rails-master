import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../config/theme/app_palette.dart';
import '../../../routes/app_routes.dart';
import '../../main/controllers/main_controller.dart';

/// Expects the booking number as the route argument.
class PaymentSuccessView extends StatelessWidget {
  const PaymentSuccessView({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0.6, end: 1),
                          duration: const Duration(milliseconds: 420),
                          curve: Curves.easeOutBack,
                          builder: (_, scale, child) =>
                              Transform.scale(scale: scale, child: child),
                          child: Container(
                            width: 96,
                            height: 96,
                            decoration: BoxDecoration(
                                color: p.successSoft, shape: BoxShape.circle),
                            child: Icon(Icons.check_rounded,
                                size: 52, color: p.success),
                          ),
                        ),
                        const SizedBox(height: 28),
                        Text('Payment Successful!',
                            style: context.text.displaySmall,
                            textAlign: TextAlign.center),
                        const SizedBox(height: 8),
                        Text(
                          'Your seat is booked. Show the QR code on your '
                          'ticket at the station.',
                          style: context.text.bodyLarge
                              ?.copyWith(color: p.muted),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 28),
                        Text('Ticket number', style: context.text.bodySmall),
                        Text(
                          Get.arguments?.toString() ?? 'N/A',
                          style: context.text.displayLarge
                              ?.copyWith(color: p.brand),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Get.offAllNamed(AppRoutes.MAIN,
                      arguments: MainController.ticketsTab),
                  child: const Text('View Ticket'),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Get.offAllNamed(AppRoutes.MAIN),
                  child: const Text('Back to Home'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
