import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:paystack_flutter_sdk/paystack_flutter_sdk.dart';
import '../utils/api_endpoints.dart';
import 'api_service.dart';

/// Opens the Paystack checkout and returns the status it reports.
typedef CheckoutLauncher = Future<String> Function(String accessCode);

class PaymentResult {
  final bool isPaid;

  /// Why the booking isn't paid yet. Empty when it is.
  final String message;

  const PaymentResult.paid()
      : isPaid = true,
        message = '';
  const PaymentResult.notPaid(this.message) : isPaid = false;
}

/// Pays for a booking. The same call serves the first payment and any retry.
class PaymentService extends GetxService {
  static const String _paystackPublicKey =
      'pk_test_d770b204243e0dfc1cd0e1007886b625c765d2e5';

  final ApiService _apiService = Get.find();
  final CheckoutLauncher _launchCheckout;

  PaymentService({CheckoutLauncher? launchCheckout})
      : _launchCheckout = launchCheckout ?? _launchPaystack;

  static Future<String> _launchPaystack(String accessCode) async {
    final paystack = Paystack();
    await paystack.initialize(_paystackPublicKey, true);
    return (await paystack.launch(accessCode)).status;
  }

  /// Throws a message for the customer if the payment can't be started.
  Future<PaymentResult> pay(int bookingId) async {
    final started = (await _apiService.post(
      ApiEndpoints.initializePayment,
      data: {'bookingId': bookingId},
    ))
        .data;

    // An earlier attempt had gone through after all
    if (started['status'] == 'Paid') return const PaymentResult.paid();

    final accessCode = started['accessCode'];
    final reference = started['reference'];
    if (accessCode == null || reference == null) {
      throw 'Could not start the payment. Please try again.';
    }

    var checkoutStatus = '';
    try {
      checkoutStatus = await _launchCheckout(accessCode);
    } catch (e) {
      debugPrint('Paystack checkout error: $e');
    }

    // Ask the server whatever the checkout said: only the server's answer counts, and a
    // checkout that was closed or crashed may still have taken the money.
    try {
      final verified =
          (await _apiService.get(ApiEndpoints.verifyPayment(reference))).data;
      if (verified['status'] == 'Paid') return const PaymentResult.paid();
      return const PaymentResult.notPaid('Your payment was not completed.');
    } catch (e) {
      return PaymentResult.notPaid(
        checkoutStatus == 'success'
            ? '$e\nCheck this booking in My Tickets before paying again.'
            : '$e',
      );
    }
  }
}
