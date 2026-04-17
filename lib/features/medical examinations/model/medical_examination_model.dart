class MedicalExaminationModel {
  final String id;
  final String name;
  final double medicalExaminationPercent;
  final double clinicPercent;
  final double price;
  final int? isActive;

  MedicalExaminationModel({
    required this.id,
    required this.name,
    required this.medicalExaminationPercent,
    required this.clinicPercent,
    required this.price,
    this.isActive,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'medical_examination_percent': medicalExaminationPercent,
      'clinic_percent': clinicPercent,
      'price': price,
      'is_active': isActive,
    };
  }

  factory MedicalExaminationModel.fromMap(Map<String, dynamic> map) {
    return MedicalExaminationModel(
      id: map['id'],
      name: map['name'],
      medicalExaminationPercent: (map['medical_examination_percent'] as num)
          .toDouble(),
      clinicPercent: (map['clinic_percent'] as num).toDouble(),
      price: (map['price'] as num).toDouble(),
      isActive: map['is_active'],
    );
  }
}
