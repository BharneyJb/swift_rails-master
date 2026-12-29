import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/payment_service.dart';
import '../../../core/services/reminder_service.dart';
import '../../../core/utils/api_endpoints.dart';
import '../../../data/models/paid_trip.dart';
import '../../../data/models/trip.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/app_snack.dart';

class TicketsController extends GetxController {
  final ApiService _apiService = Get.find();

  final RxList tickets = [].obs;
  final RxBool isLoading = false.obs;
  final RxBool hasError = false.obs;
  final RxBool isPaying = false.obs;
  final RxBool isCancelling = false.obs;

  @override
  void onInit() {
    super.onInit();
    fetchTickets();
  }

  List<Trip> get trips =>
      tickets.map((t) => Trip(Map<String, dynamic>.from(t))).toList();

  /// Trips still to take or pay for, soonest first.
  List<Trip> get upcoming => trips.where((t) => t.isUpcoming).toList()
    ..sort((a, b) => _byDeparture(a, b));

  /// Trips taken, and bookings that came to nothing. Latest first.
  List<Trip> get past => trips.where((t) => !t.isUpcoming).toList()
    ..sort((a, b) => _byDeparture(b, a));

  /// Trips that were paid for and have left. Latest first.
  List<Trip> get completed => past.where((t) => t.isCompleted).toList();

  /// The next train this passenger has a ticket for.
  Trip? get nextTrip => upcoming
      .firstWhereOrNull((t) => t.status.isPaid && t.departure != null);

  /// A paid trip on its way, or that arrived a short while ago. Goes by the
  /// timetable, because the server doesn't follow trains.
  Trip? get currentTrip => past.firstWhereOrNull((t) =>
      t.isCompleted &&
      t.arrival != null &&
      DateTime.now().isBefore(t.arrival!.add(_welcomeFor)));

  /// How long after an arrival the passenger is still welcomed.
  static const _welcomeFor = Duration(hours: 3);

  /// An unpaid booking whose seat is being held.
  Trip? get awaitingPayment => upcoming.firstWhereOrNull(
      (t) => t.heldUntil?.isAfter(DateTime.now()) ?? false);

  static int _byDeparture(Trip a, Trip b) {
    if (a.departure == null || b.departure == null) return 0;
    return a.departure!.compareTo(b.departure!);
  }

  Future<void> fetchTickets() async {
    try {
      isLoading.value = true;
      hasError.value = false;
      final response = await _apiService.get(ApiEndpoints.bookings);

      if (response.statusCode == 200) {
        // API may return a bare array or {bookings: [...]}
        final dynamic raw = response.data;
        if (raw is List) {
          tickets.value = raw;
        } else if (raw is Map) {
          tickets.value = raw['bookings'] ?? raw['data'] ?? [];
        } else {
          tickets.value = [];
        }
        if (Get.isRegistered<ReminderService>()) {
          Get.find<ReminderService>().sync(trips);
        }
      }
    } catch (e) {
      debugPrint('Error fetching tickets: $e');
      // Tickets already on the screen stay there: someone may be at the gate
      hasError.value = true;
    } finally {
      isLoading.value = false;
    }
  }

  /// Starts or retries payment for a booking that isn't paid yet
  Future<void> completePayment(int bookingId) async {
    if (isPaying.value) return;
    try {
      isPaying.value = true;
      final result = await Get.find<PaymentService>().pay(bookingId);
      if (result.isPaid) {
        final trip = trips.firstWhereOrNull((t) => t.id == bookingId);
        Get.offAllNamed(AppRoutes.PAYMENT_SUCCESS,
            arguments: PaidTrip(
              bookingId: '$bookingId',
              from: trip?.data['fromStation']?.toString(),
              to: trip?.data['toStation']?.toString(),
              departure: trip?.departure,
              arrival: trip?.arrival,
              seat: trip?.data['seats']?.toString(),
            ));
        return;
      }
      AppSnack.error('Payment not completed', result.message);
    } catch (e) {
      AppSnack.error('Payment failed', e.toString());
    } finally {
      isPaying.value = false;
    }
    await fetchTickets();
  }

  /// Gives up an unpaid booking so its seat is free. Returns true if it worked.
  Future<bool> cancelBooking(int bookingId) async {
    if (isCancelling.value) return false;
    try {
      isCancelling.value = true;
      await _apiService.post(ApiEndpoints.cancelBooking('$bookingId'));
      AppSnack.success('Booking cancelled', 'Your seat has been released.');
      return true;
    } catch (e) {
      AppSnack.error('Could not cancel', e.toString());
      return false;
    } finally {
      isCancelling.value = false;
      await fetchTickets();
    }
  }
}
