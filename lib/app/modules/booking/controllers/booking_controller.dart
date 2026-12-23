import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:swyft_rails/app/routes/app_routes.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/payment_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/utils/api_endpoints.dart';
import '../../../data/models/paid_trip.dart';
import '../../../data/models/schedule_model.dart';
import '../../../data/models/seat_model.dart';
import '../../../data/models/coach_model.dart';
import '../../../data/models/travel_class_model.dart';
import '../../../data/models/booking_model.dart';
import '../../../data/models/user_model.dart';
import '../../../widgets/app_snack.dart';
import '../../tickets/controllers/tickets_controller.dart';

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
      AppSnack.error('Something went wrong', e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  /// Stores selected travel class and fetches available seats
  Future<void> selectTravelClass(TravelClassModel travelClass) async {
    if (selectedTravelClass.value?.travelClassId != travelClass.travelClassId) {
      // A seat belongs to one class, so it can't be carried over to another
      selectedSeat.value = null;
      selectedCoach.value = null;
      coachesWithSeats.clear();
    }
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
      _dropSeatIfTaken();
    } catch (e) {
      AppSnack.error('Something went wrong', e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  /// Someone else may have booked the chosen seat. A seat held by this customer's own
  /// booking also shows as taken, so it is kept.
  void _dropSeatIfTaken() {
    final seat = selectedSeat.value;
    if (seat == null || bookingId.value.isNotEmpty) return;
    final isFree = coachesWithSeats.any((coach) =>
        coach.seats.any((s) => s.id == seat.id && s.status == 'Available'));
    if (!isFree) {
      selectedSeat.value = null;
      selectedCoach.value = null;
    }
  }

  /// Fills in the passenger's details from the signed-in customer's profile.
  void useMyDetails() {
    final data = Get.find<StorageService>().userData;
    if (data == null) return;
    final user = UserModel.fromJson(data);
    void fill(TextEditingController field, RxString value, String? saved) {
      if (saved == null || saved.isEmpty) return;
      field.text = saved;
      value.value = saved;
    }

    fill(phoneController, phone, user.phone);
    fill(emailController, email, user.email);
    fill(ninController, nin, user.nin);
  }

  /// Selects a seat if it is Available
  void selectSeat(SeatModel seat) {
    if (seat.status != 'Available') {
      AppSnack.error('Seat unavailable',
          'Sorry, ${seat.code} has just been booked. Please select another seat.');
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
      AppSnack.error('No seat chosen', 'Please select a seat');
      return;
    }

    try {
      isLoading.value = true;
      await _ensureBooking();

      final result = await _paymentService.pay(int.parse(bookingId.value));
      if (result.isPaid) {
        Get.offAllNamed(AppRoutes.PAYMENT_SUCCESS, arguments: _paidTrip);
        return;
      }

      AppSnack.error(
        'Payment not completed',
        '${result.message}\nYour seat is held for a few minutes. '
            'You can try again here or from My Tickets.',
      );
      _refreshTickets();
    } catch (e) {
      debugPrint('Booking or payment error: $e');
      AppSnack.error('Payment failed', e.toString());
      // The seat may have just been taken, so don't leave an old seat map behind
      await fetchSeatsForClass();
      _refreshTickets();
    } finally {
      isLoading.value = false;
    }
  }

  PaidTrip get _paidTrip => PaidTrip(
        bookingId: bookingId.value,
        from: selectedSchedule.value?.from,
        to: selectedSchedule.value?.to,
        departure: selectedSchedule.value?.departureTime,
        arrival: selectedSchedule.value?.arrivalTime,
        seat: selectedSeat.value?.code,
      );

  /// Shows the unpaid booking on the Home and Tickets tabs.
  void _refreshTickets() {
    if (Get.isRegistered<TicketsController>()) {
      Get.find<TicketsController>().fetchTickets();
    }
  }

  double get totalPrice => priceFor(passengerType.value);

  /// The fare for an 'Adult' or a 'Child' in the chosen class.
  double priceFor(String type) {
    final travelClass = selectedTravelClass.value;
    if (travelClass == null) return 0.0;
    return type == 'Adult' ? travelClass.adultAmount : travelClass.childAmount;
  }
}
