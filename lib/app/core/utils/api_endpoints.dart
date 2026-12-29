class ApiEndpoints {
  // Base URL - Update with your backend server IP and port
  static const String baseUrl =
      'https://trainticketingplatform-production.up.railway.app';
  // Auth Endpoints
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String verifyOtp = '/verify-otp';
  static const String resetPassword = '/reset-password';

  // Staff Endpoints (need a token from adminLogin)
  static const String adminLogin = '/admin/login';
  static const String adminTrains = '/admin/trains';
  static String adminTrainDetails(int id) => '/admin/trains/$id';
  static const String adminStations = '/admin/stations';
  static String adminStationDetails(int id) => '/admin/stations/$id';
  static const String adminBookings = '/admin/bookings';
  static String adminCancelBooking(int id) => '/admin/bookings/$id/cancel';
  static String adminRefundBooking(int id) => '/admin/bookings/$id/refund';
  static const String adminBoardTicket = '/admin/tickets/board';
  static const String adminSchedules = '/admin/schedules';
  static String adminScheduleDetails(int id) => '/admin/schedules/$id';
  static const String adminCoaches = '/admin/coaches';
  static String adminCoachDetails(int id) => '/admin/coaches/$id';
  static String adminCoachSeats(int id) => '/admin/coaches/$id/seats';
  static String adminSeatStatus(int id) => '/admin/seats/$id/status';
  static const String adminTravelClasses = '/admin/travelclasses';
  static const String adminFaresPricing = '/admin/fares/pricing';
  static String adminClassPricing(int travelClassId) =>
      '/admin/fares/pricing/$travelClassId';

  // Customer Endpoints
  static const String profile = '/customers';
  static const String updateProfile = '/customers';

  // Train & Station Endpoints
  static const String trains = '/trains';
  static const String stations = '/stations';
  static const String schedules = '/schedules';
  static const String schedulesUpcoming = '/schedules/upcoming';
  static const String coaches = '/coaches';
  static String trainDetails(int id) => '/trains/$id';
  static String stationDetails(int id) => '/stations/$id';
  static String scheduleDetails(int id) => '/schedules/$id';
  static String schedulesByRoute(int fromStationId, int toStationId) =>
      '/schedules/route/$fromStationId/$toStationId';
  static String coachDetails(int id) => '/coaches/$id';

  // Booking Endpoints
  static const String bookings = '/bookings';
  static const String createBooking = '/bookings';
  static String bookingDetails(int id) => '/bookings/$id';
  static String cancelBooking(String id) => '/bookings/$id/cancel';
  static const String initializePayment = '/payments/initialize';
  static String verifyPayment(String reference) =>
      '/payments/verify/$reference';

  // Seat Endpoints
  static const String seats = '/seats';
  static String seatDetails(int id) => '/seats/$id';
  static const String bookedSeats = '/booked-seats';

  // Fare Endpoints
  static const String fares = '/fares';
  static const String faresPricing = '/fares/pricing';
  static String fareDetails(int id) => '/fares/$id';

  // Schedule Options
  static String scheduleOptions(int id) => '/schedules/$id/options';

  // Amount Endpoints
  static String amountDetails(int id) => '/amounts/$id';
}
