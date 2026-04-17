class EachClinicAccountModel {
  final String id;
  final String name;
  final double totalAmount;
  final String createdAt;

  EachClinicAccountModel({
    required this.id,
    required this.name,
    required this.totalAmount,
    required this.createdAt,
  });

  factory EachClinicAccountModel.fromMap(Map<String, dynamic> map) {
    return EachClinicAccountModel(
      id: map['id'],
      name: map['name'],
      totalAmount: (map['total_amount'] ?? 0).toDouble(),
      createdAt: map['created_at'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'total_amount': totalAmount,
      'created_at': createdAt,
    };
  }
}
