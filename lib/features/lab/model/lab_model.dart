class LabModel {
  final String id;
  final String name;
  final double labPercent;
  final double clinicPercent;
  final double price;
  final int isActice;

  LabModel({
    required this.id,
    required this.name,
    required this.labPercent,
    required this.clinicPercent,
    required this.price,
    required this.isActice,
  });
  factory LabModel.fromMap(Map<String, dynamic> map) {
    return LabModel(
      id: map['id'],
      name: map['name'],
      labPercent: (map['lab_percent'] as num).toDouble(),
      clinicPercent: (map['clinic_percent'] as num).toDouble(),
      price: (map['price'] as num).toDouble(),
      isActice: map['is_active'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'lab_percent': labPercent,
      'clinic_percent': clinicPercent,
      'price': price,
      'is_active': isActice,
    };
  }
}
