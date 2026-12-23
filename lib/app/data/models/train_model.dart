class TrainModel {
  final int id;
  final String code;

  TrainModel({required this.id, required this.code});

  factory TrainModel.fromJson(Map<String, dynamic> json) {
    return TrainModel(
      id: json['id'] ?? 0,
      code: json['code'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {'code': code};
}
