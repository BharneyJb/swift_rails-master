class StationModel {
  final int id;
  final String name;
  final String city;
  final String code;
  final String? address;

  StationModel({
    required this.id,
    required this.name,
    required this.city,
    required this.code,
    this.address,
  });

  factory StationModel.fromJson(Map<String, dynamic> json) {
    return StationModel(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      city: json['city'] ?? '',
      code: json['stationCode'] ?? json['code'] ?? json['station_code'] ?? '',
      address: json['address'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'stationCode': code,
      'name': name,
      'city': city,
    };
  }

  /// "Moniya, Ibadan", or just the name when it already says the city.
  String get nameAndCity =>
      city.isEmpty || name.toLowerCase().contains(city.toLowerCase())
          ? name
          : '$name, $city';

  @override
  String toString() => name;
}
