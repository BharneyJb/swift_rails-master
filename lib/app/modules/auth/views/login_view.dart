import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import '../../../../views/utils/form_validators.dart';
import '../../../config/theme/app_palette.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/app_widgets.dart';
import '../../../widgets/train_backdrop.dart';
import '../controllers/auth_controller.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  AuthController get controller => Get.find<AuthController>();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light
          .copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        body: SingleChildScrollView(
          child: Column(
            children: [
              Container(
                height: top + 190,
                width: double.infinity,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: p.hero,
                  borderRadius:
                      const BorderRadius.vertical(bottom: Radius.circular(28)),
                ),
                child: Stack(
                  children: [
                    const Positioned.fill(child: TrainBackdrop()),
                    Positioned(
                      left: 24,
                      top: top + 24,
                      child: Image.asset('assets/images/logo_horizontal.png',
                          width: 168, semanticLabel: 'SwyftRails'),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Welcome back', style: context.text.displaySmall),
                      const SizedBox(height: 4),
                      Text(
                        'Log in to book trains and see your tickets.',
                        style:
                            context.text.bodyMedium?.copyWith(color: p.muted),
                      ),
                      const SizedBox(height: 24),
                      TextFormField(
                        controller: controller.loginEmailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          hintText: 'Enter your email',
                          prefixIcon: Icon(Iconsax.sms),
                        ),
                        validator: FormValidators.email,
                      ),
                      const SizedBox(height: 16),
                      Obx(() => TextFormField(
                            controller: controller.loginPasswordController,
                            obscureText:
                                !controller.isLoginPasswordVisible.value,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) {
                              if (!controller.isLoginLoading.value) {
                                controller.login(_formKey);
                              }
                            },
                            decoration: InputDecoration(
                              labelText: 'Password',
                              hintText: 'Enter your password',
                              prefixIcon: const Icon(Iconsax.lock),
                              suffixIcon: IconButton(
                                tooltip: controller.isLoginPasswordVisible.value
                                    ? 'Hide password'
                                    : 'Show password',
                                icon: Icon(
                                  controller.isLoginPasswordVisible.value
                                      ? Iconsax.eye
                                      : Iconsax.eye_slash,
                                ),
                                onPressed:
                                    controller.toggleLoginPasswordVisibility,
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter your password';
                              }
                              if (value.length < 6) {
                                return 'Password must be at least 6 characters';
                              }
                              return null;
                            },
                          )),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () =>
                              Get.toNamed(AppRoutes.FORGOT_PASSWORD),
                          child: const Text('Forgot password?'),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Obx(() => BusyButton(
                            label: 'Log in',
                            busy: controller.isLoginLoading.value,
                            onPressed: () => controller.login(_formKey),
                          )),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () => Get.toNamed(AppRoutes.REGISTER),
                          child: const Text('Create an account'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: TextButton(
                          onPressed: () => Get.toNamed(AppRoutes.ADMIN_LOGIN),
                          style: TextButton.styleFrom(foregroundColor: p.muted),
                          child: const Text('Staff sign in'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
