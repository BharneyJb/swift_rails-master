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

  // More than one traveller: [selectedSeat] belongs to the person booking, and
  // the others' seats are listed here
  static const maxPassengers = 6;
  final RxInt passengerCount = 1.obs;
  final RxList<SeatModel> extraSeats = <SeatModel>[].obs;
  final RxMap<int, String> extraTypes = <int, String>{}.obs; // by seat id

  List<SeatModel> get seats => [
        if (selectedSeat.value != null) selectedSeat.value!,
        ...extraSeats,
      ];
  bool get hasAllSeats => seats.length == passengerCount.value;
  bool isChosen(SeatModel seat) => seats.any((s) => s.id == seat.id);
  String typeOf(SeatModel seat) => extraTypes[seat.id] ?? 'Adult';
  String get seatCodes => seats.map((s) => s.code).join(', ');

  void setPassengerCount(int count) {
    passengerCount.value = count.clamp(1, maxPassengers);
    while (extraSeats.length >= passengerCount.value) {
      extraSeats.removeLast();
    }
  }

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
    passengerCount.value = 1;
    extraSeats.clear();
    extraTypes.clear();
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
      extraSeats.clear();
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
    if (selectedSeat.value == null || bookingId.value.isNotEmpty) return;
    bool isFree(SeatModel seat) => coachesWithSeats.any((coach) =>
        coach.seats.any((s) => s.id == seat.id && s.status == 'Available'));
    extraSeats.removeWhere((seat) => !isFree(seat));
    if (!isFree(selectedSeat.value!)) _removeSeat(selectedSeat.value!);
  }

  /// Drops a chosen seat. If it was the first, the next one takes its place.
  void _removeSeat(SeatModel seat) {
    if (selectedSeat.value?.id == seat.id) {
      selectedSeat.value = extraSeats.isEmpty ? null : extraSeats.removeAt(0);
    } else {
      extraSeats.removeWhere((s) => s.id == seat.id);
    }
    _showCoachOfFirstSeat();
  }

  void _showCoachOfFirstSeat() {
    selectedCoach.value = coachesWithSeats
        .firstWhereOrNull((c) => c.id == selectedSeat.value?.coachId);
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
    if (isChosen(seat)) {
      // With a party, tapping a chosen seat gives it up
      if (passengerCount.value > 1) _removeSeat(seat);
      return;
    }
    if (selectedSeat.value == null || passengerCount.value == 1) {
      selectedSeat.value = seat;
    } else if (extraSeats.length < passengerCount.value - 1) {
      extraSeats.add(seat);
    } else {
      extraSeats[extraSeats.length - 1] = seat;
    }
    // Automatically select the coach as well
    _showCoachOfFirstSeat();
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
        },
        // Companions travel under the booker's contact details
        for (final seat in extraSeats)
          {
            'seatId': seat.id,
            'passengerType': typeOf(seat),
            'phone': phone.value,
            'email': email.value,
          },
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
    if (!hasAllSeats) {
      AppSnack.error('No seat chosen', 'Please select a seat for everyone');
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
        seat: seatCodes,
      );

  /// Shows the unpaid booking on the Home and Tickets tabs.
  void _refreshTickets() {
    if (Get.isRegistered<TicketsController>()) {
      Get.find<TicketsController>().fetchTickets();
    }
  }

  double get totalPrice => extraSeats.fold(priceFor(passengerType.value),
      (sum, seat) => sum + priceFor(typeOf(seat)));

  /// The fare for an 'Adult' or a 'Child' in the chosen class.
  double priceFor(String type) {
    final travelClass = selectedTravelClass.value;
    if (travelClass == null) return 0.0;
    return type == 'Adult' ? travelClass.adultAmount : travelClass.childAmount;
  }
}
