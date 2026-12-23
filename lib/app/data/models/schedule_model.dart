import '../../core/utils/formatters.dart';

class ScheduleModel {
  final int id;
  final String trainName;
  final String from;
  final String to;
  final DateTime departureTime;
  final DateTime arrivalTime;
  final double price;

  /// Null when the server didn't say. Searching by route doesn't return it.
  final int? availableSeats;
  final String? trainNumber;
  final String? trainClass;

  ScheduleModel({
    required this.id,
    required this.trainName,
    required this.from,
    required this.to,
    required this.departureTime,
    required this.arrivalTime,
    required this.price,
    this.availableSeats,
    this.trainNumber,
    this.trainClass,
  });

  factory ScheduleModel.fromJson(Map<String, dynamic> json) {
    // Helper: station field may be an int ID or a string name
    String stationStr(dynamic val) {
      if (val == null) return '';
      return val.toString();
    }

    return ScheduleModel(
      id: json['id'] ?? 0,
      trainName: json['trainName'] ?? json['name'] ?? json['train_name'] ?? '',
      // A route search sends the names as fromStation and toStation, and puts
      // a station number in departureStation
      from: stationStr(json['from'] ?? json['fromStation'] ?? json['departureStation'] ?? json['departure_station'] ?? ''),
      to: stationStr(json['to'] ?? json['toStation'] ?? json['arrival_station'] ?? ''),
      departureTime:
          Fmt.parse(json['departureTime'] ?? json['departure_time']) ??
              DateTime.now(),
      arrivalTime: Fmt.parse(json['arrivalTime'] ?? json['arrival_time']) ??
          DateTime.now(),
      price: ((json['price'] ?? 0) as num).toDouble(),
      availableSeats:
          ((json['available_seats'] ?? json['availableSeats']) as num?)?.toInt(),
      trainNumber: json['trainNumber'] ?? json['train_number'] ?? json['trainId']?.toString(),
      trainClass: json['train_class'] ?? json['trainClass'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'train_name': trainName,
      'from': from,
      'to': to,
      'departure_time': departureTime.toIso8601String(),
      'arrival_time': arrivalTime.toIso8601String(),
      'price': price,
      'available_seats': availableSeats,
      'train_number': trainNumber,
      'train_class': trainClass,
    };
  }

  bool get hasDeparted => departureTime.isBefore(DateTime.now());

  String get duration => Fmt.duration(departureTime, arrivalTime);
}
