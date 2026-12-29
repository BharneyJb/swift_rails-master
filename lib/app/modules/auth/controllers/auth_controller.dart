import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/utils/api_endpoints.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/app_snack.dart';
import '../../../../views/utils/form_validators.dart';

class AuthController extends GetxController {
  final ApiService _apiService = Get.find();
  final StorageService _storageService = Get.find();

  // Login Form
  final loginEmailController = TextEditingController();
  final loginPasswordController = TextEditingController();
  final RxBool isLoginPasswordVisible = false.obs;
  final RxBool isLoginLoading = false.obs;

  // Register Form
  final registerFirstNameController = TextEditingController();
  final registerSurnameController = TextEditingController();
  final registerEmailController = TextEditingController();
  final registerPhoneController = TextEditingController();
  final registerPasswordController = TextEditingController();
  final registerConfirmPasswordController = TextEditingController();
  final registerNinController = TextEditingController();
  final RxString registerGender = ''.obs;
  final Rx<DateTime?> registerDob = Rx<DateTime?>(null);
  final RxBool isRegisterPasswordVisible = false.obs;
  final RxBool isRegisterConfirmPasswordVisible = false.obs;
  final RxBool isRegisterLoading = false.obs;

  /// What the server rejected, by field name. Editing a field clears its entry.
  final RxMap<String, String> registerErrors = <String, String>{}.obs;

  // Forgot Password Form
  final forgotPasswordEmailController = TextEditingController();
  final RxBool isForgotPasswordLoading = false.obs;

  // OTP Form
  final otpController = TextEditingController();
  final RxBool isOtpLoading = false.obs;
  final RxString verificationEmail = ''.obs;

  // Reset Password Form
  final resetPasswordController = TextEditingController();
  final resetConfirmPasswordController = TextEditingController();
  final RxBool isResetPasswordVisible = false.obs;
  final RxBool isResetConfirmPasswordVisible = false.obs;
  final RxBool isResetPasswordLoading = false.obs;

  // ─── Toggle Visibility ─────────────────────────────────────────────────────

  void toggleLoginPasswordVisibility() =>
      isLoginPasswordVisible.value = !isLoginPasswordVisible.value;

  void toggleRegisterPasswordVisibility() =>
      isRegisterPasswordVisible.value = !isRegisterPasswordVisible.value;

  void toggleRegisterConfirmPasswordVisibility() =>
      isRegisterConfirmPasswordVisible.value =
          !isRegisterConfirmPasswordVisible.value;

  void toggleResetPasswordVisibility() =>
      isResetPasswordVisible.value = !isResetPasswordVisible.value;

  void toggleResetConfirmPasswordVisibility() =>
      isResetConfirmPasswordVisible.value =
          !isResetConfirmPasswordVisible.value;

  // ─── Login ─────────────────────────────────────────────────────────────────

  /// Login flow:
  ///  1. POST /login — get token + bare user stub
  ///  2. Save token & stub to storage immediately (so the next request is auth'd)
  ///  3. GET /customers — hydrate full profile (firstName, surname, phone, etc.)
  ///  4. Overwrite storage with full profile, set isLoggedIn = true
  ///  5. Navigate to MAIN
  Future<void> login(GlobalKey<FormState> formKey) async {
    if (!(formKey.currentState?.validate() ?? false)) return;
    try {
      isLoginLoading.value = true;

      final response = await _apiService.post(
        ApiEndpoints.login,
        data: {
          'email': loginEmailController.text.trim(),
          'password': loginPasswordController.text,
        },
      );

      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;

        // 1 — save token immediately (authorises the next request)
        await _storageService.saveToken(data['token'] as String);

        // 2 — save bare user stub from login response
        final userStub = data['user'] as Map<String, dynamic>;
        await _storageService.saveUserData(userStub);

        // 3 — fetch the full profile now that we have a token
        await _fetchAndStoreFullProfile();

        // 4 — mark session as active
        await _storageService.setLoggedIn(true);

        Get.offAllNamed(AppRoutes.MAIN);
      }
    } catch (e) {
      AppSnack.error(
        'Login Failed',
        e.toString(),
      );
    } finally {
      isLoginLoading.value = false;
    }
  }

  /// Calls GET /customers and merges the full profile into storage.
  /// Returns true on success, false on error (non-fatal — bare stub is still usable).
  Future<bool> _fetchAndStoreFullProfile() async {
    try {
      final profileResponse = await _apiService.get(ApiEndpoints.profile);
      if (profileResponse.statusCode == 200) {
        final profileData = profileResponse.data as Map<String, dynamic>;
        await _storageService.saveUserData(profileData);
        return true;
      }
    } catch (e) {
      debugPrint('AuthController: Could not fetch full profile after login: $e');
    }
    return false;
  }

  // ─── Register ──────────────────────────────────────────────────────────────

  /// Registration flow:
  ///  1. POST /register — create account
  ///  2. On success → navigate to LOGIN, pre-fill email
  ///
  /// [checkForm] validates every field, shows the first one that is wrong and
  /// returns true if there is none.
  Future<void> register(bool Function() checkForm) async {
    registerErrors.clear();
    if (!checkForm()) return;

    try {
      isRegisterLoading.value = true;

      final response = await _apiService.post(
        ApiEndpoints.register,
        data: {
          'firstName': registerFirstNameController.text.trim(),
          'surname': registerSurnameController.text.trim(),
          'email': registerEmailController.text.trim(),
          'phone':
              FormValidators.cleanPhone(registerPhoneController.text),
          'gender': registerGender.value,
          'dob': _formatDate(registerDob.value!),
          'nin': registerNinController.text.trim(),
          'password': registerPasswordController.text,
        },
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        // Pre-fill the login email for convenience
        loginEmailController.text = registerEmailController.text.trim();

        Get.offAllNamed(AppRoutes.LOGIN);
        Get.snackbar(
          'Account Created!',
          'Registration successful. Please log in.',
        );
      }
    } catch (e) {
      var message = e.toString();
      if (e is ApiException && e.fieldErrors.isNotEmpty) {
        registerErrors.addAll(e.fieldErrors);
        message = 'Please fix the fields marked in red.';
        // The fields show their errors on the next frame
        await WidgetsBinding.instance.endOfFrame;
        checkForm();
      }
      AppSnack.error(
        'Registration Failed',
        message,
      );
    } finally {
      isRegisterLoading.value = false;
    }
  }

  String _formatDate(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  // ─── Forgot Password ───────────────────────────────────────────────────────
  // Three steps: ask for a code, check it, then set the new password. The server
  // checks the code again at the last step, so skipping a screen gains nothing.

  Future<void> forgotPassword([GlobalKey<FormState>? formKey]) async {
    if (formKey != null && !(formKey.currentState?.validate() ?? false)) {
      return;
    }
    // "Send again" has no form: it reuses the address the first code went to
    final email = formKey == null
        ? verificationEmail.value
        : forgotPasswordEmailController.text.trim();

    try {
      isForgotPasswordLoading.value = true;
      await _apiService
          .post(ApiEndpoints.forgotPassword, data: {'email': email});
      verificationEmail.value = email;
      otpController.clear();
      if (formKey != null) Get.toNamed(AppRoutes.VERIFY_OTP);
      AppSnack.info('Check your email',
          'If that address has an account, a code is on its way.');
    } catch (e) {
      AppSnack.error('Could not send the code', e.toString());
    } finally {
      isForgotPasswordLoading.value = false;
    }
  }

  // ─── Verify OTP ────────────────────────────────────────────────────────────

  Future<void> verifyOtp() async {
    if (isOtpLoading.value) return;
    if (otpController.text.length != 6) {
      AppSnack.error('Check the code', 'Please enter the 6-digit code');
      return;
    }

    try {
      isOtpLoading.value = true;
      await _apiService.post(ApiEndpoints.verifyOtp, data: {
        'email': verificationEmail.value,
        'code': otpController.text,
      });
      resetPasswordController.clear();
      resetConfirmPasswordController.clear();
      Get.toNamed(AppRoutes.RESET_PASSWORD);
    } catch (e) {
      AppSnack.error('Code not accepted', e.toString());
    } finally {
      isOtpLoading.value = false;
    }
  }

  // ─── Reset Password ────────────────────────────────────────────────────────

  Future<void> resetPassword(GlobalKey<FormState> formKey) async {
    if (!(formKey.currentState?.validate() ?? false)) return;

    try {
      isResetPasswordLoading.value = true;
      await _apiService.post(ApiEndpoints.resetPassword, data: {
        'email': verificationEmail.value,
        'code': otpController.text,
        'password': resetPasswordController.text,
      });
      loginEmailController.text = verificationEmail.value;
      Get.offAllNamed(AppRoutes.LOGIN);
      AppSnack.success('Password changed', 'Log in with your new password.');
    } catch (e) {
      AppSnack.error('Could not change the password', e.toString());
    } finally {
      isResetPasswordLoading.value = false;
    }
  }

  @override
  void onClose() {
    // Controllers are disposed here when the AuthController is removed from memory.
    // To avoid "used after disposed" errors during rapid navigation or rebuilds,
    // we ensure they are only disposed when the controller is truly finished.
    loginEmailController.dispose();
    loginPasswordController.dispose();
    registerFirstNameController.dispose();
    registerSurnameController.dispose();
    registerEmailController.dispose();
    registerPhoneController.dispose();
    registerPasswordController.dispose();
    registerConfirmPasswordController.dispose();
    registerNinController.dispose();
    forgotPasswordEmailController.dispose();
    otpController.dispose();
    resetPasswordController.dispose();
    resetConfirmPasswordController.dispose();
    super.onClose();
  }
}
