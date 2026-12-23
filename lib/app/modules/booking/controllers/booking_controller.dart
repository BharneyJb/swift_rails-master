import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:swyft_rails/app/routes/app_routes.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/payment_service.dart';
import '../../../core/utils/api_endpoints.dart';
import '../../../data/models/schedule_model.dart';
import '../../../data/models/seat_model.dart';
import '../../../data/models/coach_model.dart';
import '../../../data/models/travel_class_model.dart';
import '../../../data/models/booking_model.dart';

class BookingController extends GetxController {
  final ApiService _apiService = Get.find();

  final PaymentService _paymentService = Get.find();

  // --- STATE ---

  // Schedule selection (passed from search)
  final Rxn<ScheduleModel> selectedSchedule = Rxn<ScheduleModel>();

  // Step 2: Travel Class Selection
  final RxList<TravelClassModel> fareOptions = <TravelClassModel>[].obs;
  final Rxn<TravelClassModel> selectedTravelClass = Rxn<TravelClassModel>();

  // Step 3: Seat Selection
  final RxList<CoachModel> coachesWithSeats = <CoachModel>[].obs;
  final Rxn<CoachModel> selectedCoach = Rxn<CoachModel>();
  final Rxn<SeatModel> selectedSeat = Rxn<SeatModel>();

  // Step 4: Passenger Details
  final RxString passengerType = 'Adult'.obs;
  final RxString phone = ''.obs;
  final RxString email = ''.obs;
  final RxString nin = ''.obs;

  // Controllers for Passenger View
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController ninController = TextEditingController();

  // Final Step: Booking Result
  final RxString bookingId = ''.obs;
  String _bookedDetails = ''; // what bookingId was made with
  final RxBool isLoading = false.obs;

  // --- METHODS ---

  /// Initializes the booking process for a specific schedule
  void initForSchedule(ScheduleModel schedule) {
    selectedSchedule.value = schedule;
    selectedTravelClass.value = null;
    selectedCoach.value = null;
    selectedSeat.value = null;
    passengerType.value = 'Adult';
    phone.value = '';
    email.value = '';
    nin.value = '';
    bookingId.value = '';
    _bookedDetails = '';

    phoneController.clear();
    emailController.clear();
    ninController.clear();

    fetchFareOptions();
  }

  /// GET /fares/pricing
  Future<void> fetchFareOptions() async {
    try {
      isLoading.value = true;
      final response = await _apiService.get(ApiEndpoints.faresPricing);
      final List data = response.data;
      fareOptions
          .assignAll(data.map((e) => TravelClassModel.fromJson(e)).toList());
    } catch (e) {
      Get.snackbar('Error', e.toString(), snackPosition: SnackPosition.BOTTOM);
    } finally {
      isLoading.value = false;
    }
  }

  /// Stores selected travel class and fetches available seats
  Future<void> selectTravelClass(TravelClassModel travelClass) async {
    selectedTravelClass.value = travelClass;
    await fetchSeatsForClass();
  }

  /// GET /schedules/:id/options?travelClassId=N
  Future<void> fetchSeatsForClass() async {
    if (selectedSchedule.value == null || selectedTravelClass.value == null) {
      return;
    }

    try {
      isLoading.value = true;
      final response = await _apiService.get(
        ApiEndpoints.scheduleOptions(selectedSchedule.value!.id),
        queryParameters: {
          'travelClassId': selectedTravelClass.value!.travelClassId
        },
      );

      // Backend returns {schedule, travelClass, coaches: [...]}
      final List coachesData = response.data['coaches'];
      coachesWithSeats
          .assignAll(coachesData.map((e) => CoachModel.fromJson(e)).toList());
    } catch (e) {
      Get.snackbar('Error', e.toString(), snackPosition: SnackPosition.BOTTOM);
    } finally {
      isLoading.value = false;
    }
  }

  /// Selects a seat if it is Available
  void selectSeat(SeatModel seat) {
    if (seat.status != 'Available') {
      Get.snackbar('Seat unavailable',
          'Sorry, ${seat.code} has just been booked. Please select another seat.',
          snackPosition: SnackPosition.BOTTOM);
      return;
    }
    selectedSeat.value = seat;
    // Automatically select the coach as well
    selectedCoach.value =
        coachesWithSeats.firstWhere((c) => c.id == seat.coachId);
  }

  /// Makes sure there is an unpaid booking for the current choices.
  ///
  /// A retry reuses the booking it already made, because that booking holds the seat. If
  /// the customer went back and changed something, the old one is cancelled first.
  Future<void> _ensureBooking() async {
    final payload = {
      'scheduleId': selectedSchedule.value!.id,
      'travelClassId': selectedTravelClass.value!.travelClassId,
      'passengers': [
        {
          'seatId': selectedSeat.value!.id,
          'passengerType': passengerType.value,
          'phone': phone.value,
          'email': email.value,
          'nin': nin.value,
        }
      ],
    };
    final details = jsonEncode(payload);

    if (bookingId.value.isNotEmpty) {
      if (details == _bookedDetails) return;
      await _apiService.post(ApiEndpoints.cancelBooking(bookingId.value));
      bookingId.value = '';
    }

    final response = await _apiService.post(
      ApiEndpoints.createBooking,
      data: payload,
    );
    bookingId.value = BookingModel.fromJson(response.data).bookingId;
    _bookedDetails = details;
  }

  Future<void> startPayment() async {
    if (isLoading.value) return;
    if (selectedSeat.value == null) {
      Get.snackbar('Error', 'Please select a seat',
          snackPosition: SnackPosition.BOTTOM);
      return;
    }

    try {
      isLoading.value = true;
      await _ensureBooking();

      final result = await _paymentService.pay(int.parse(bookingId.value));
      if (result.isPaid) {
        Get.offAllNamed(AppRoutes.PAYMENT_SUCCESS, arguments: bookingId.value);
        return;
      }

      Get.snackbar(
        'Payment not completed',
        '${result.message}\nYour seat is held for a few minutes. '
            'You can try again here or from My Tickets.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      debugPrint('Booking or payment error: $e');
      Get.snackbar('Payment failed', e.toString(),
          snackPosition: SnackPosition.BOTTOM);
      // The seat may have just been taken, so don't leave an old seat map behind
      await fetchSeatsForClass();
    } finally {
      isLoading.value = false;
    }
  }

  double get totalPrice {
    if (selectedTravelClass.value == null) return 0.0;
    return passengerType.value == 'Adult'
        ? selectedTravelClass.value!.adultAmount
        : selectedTravelClass.value!.childAmount;
  }
}
