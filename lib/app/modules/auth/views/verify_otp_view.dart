import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pinput/pinput.dart';
import '../../../config/theme/app_palette.dart';
import '../controllers/auth_controller.dart';

class VerifyOtpView extends GetView<AuthController> {
  const VerifyOtpView({super.key});

  @override
  Widget build(BuildContext context) {
    final defaultPinTheme = PinTheme(
      width: 56,
      height: 56,
      textStyle: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
      ),
      decoration: BoxDecoration(
        border: Border.all(color: context.palette.line),
        borderRadius: BorderRadius.circular(12),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Verify OTP'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 40),
              Icon(
                Icons.mark_email_read_outlined,
                size: 80,
                color: context.palette.brand,
              ),
              const SizedBox(height: 24),
              Text(
                'Enter Verification Code',
                style: Theme.of(context).textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Obx(() => Text(
                'We sent a code to ${controller.verificationEmail.value}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: context.palette.muted,
                ),
                textAlign: TextAlign.center,
              )),
              const SizedBox(height: 40),
              
              // OTP Input
              Pinput(
                controller: controller.otpController,
                length: 6,
                defaultPinTheme: defaultPinTheme,
                focusedPinTheme: defaultPinTheme.copyWith(
                  decoration: defaultPinTheme.decoration!.copyWith(
                    border: Border.all(color: context.palette.brand, width: 2),
                  ),
                ),
                onCompleted: (pin) => controller.verifyOtp(),
              ),
              const SizedBox(height: 32),
              
              // Verify Button
              Obx(() => SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: controller.isOtpLoading.value
                      ? null
                      : controller.verifyOtp,
                  child: controller.isOtpLoading.value
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('Verify'),
                ),
              )),
              const SizedBox(height: 16),
              
              // Resend OTP
              TextButton(
                onPressed: controller.forgotPassword,
                child: const Text('Resend OTP'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
