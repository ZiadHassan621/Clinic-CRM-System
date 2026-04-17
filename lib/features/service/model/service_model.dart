class ServiceModel {
  final String id;
  final String name;
  final double price;
  final double clinicPercent;
  final double servicePercent;
  final int allowDownPayment;
  final int isActive;

  ServiceModel({
    required this.id,
    required this.name,
    required this.price,
    required this.clinicPercent,
    required this.servicePercent,
    required this.allowDownPayment,
    required this.isActive,
  });

  factory ServiceModel.fromMap(Map<String, dynamic> map) {
    return ServiceModel(
      id: map['id'],
      name: map['name'],
      price: map['price'],
      clinicPercent: map['clinic_percent'],
      servicePercent: map['service_percent'],
      allowDownPayment: map['allow_down_payment'],
      isActive: map['is_active'],
    );
  }
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'clinic_percent': clinicPercent,
      'service_percent': servicePercent,
      'allow_down_payment': allowDownPayment,
      'is_active': isActive,
    };
  }
}
