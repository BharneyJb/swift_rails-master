import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/utils/api_endpoints.dart';
import '../../../routes/app_routes.dart';

class AdminLoginController extends GetxController {
  final ApiService _apiService = Get.find();
  final StorageService _storageService = Get.find();

  final formKey = GlobalKey<FormState>();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final RxBool isPasswordVisible = false.obs;
  final RxBool isLoading = false.obs;

  void togglePasswordVisibility() =>
      isPasswordVisible.value = !isPasswordVisible.value;

  Future<void> login() async {
    if (!formKey.currentState!.validate()) return;
    try {
      isLoading.value = true;
      final email = emailController.text.trim();

      final response = await _apiService.post(
        ApiEndpoints.adminLogin,
        data: {'email': email, 'password': passwordController.text},
      );

      // /admin/login returns only a token, so keep the email that was typed.
      await _storageService.saveToken(response.data['token'] as String);
      await _storageService.saveUserData({
        'email': email,
        'role': StorageService.adminRole,
      });
      await _storageService.setLoggedIn(true);

      Get.offAllNamed(AppRoutes.ADMIN_DASHBOARD);
    } catch (e) {
      Get.snackbar(
        'Sign In Failed',
        e.toString(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    emailController.dispose();
    passwordController.dispose();
    super.onClose();
  }
}
