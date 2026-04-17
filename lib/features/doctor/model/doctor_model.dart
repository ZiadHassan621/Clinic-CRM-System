class DoctorModel {
  final String id;
  final String name;
  final String clinicId;
  final double price;
  final double doctorPercent;
  final double clinicPercent;
  final int isActive;

  DoctorModel({
    required this.id,
    required this.name,
    required this.clinicId,
    required this.price,
    required this.clinicPercent,
    required this.doctorPercent,
    required this.isActive,
  });

  factory DoctorModel.fromMap(Map<String, dynamic> map) {
    return DoctorModel(
      id: map['id'],
      name: map['name'],
      clinicId: map['clinic_id'],
      price: (map['price'] as num).toDouble(),
      clinicPercent: (map['clinic_percent'] as num).toDouble(),
      doctorPercent: (map['doctor_percent'] as num).toDouble(),
      isActive: map['is_active'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'clinic_id': clinicId,
      'price': price,
      'doctor_percent': doctorPercent,
      'clinic_percent': clinicPercent,
      'is_active': isActive,
    };
  }
}
