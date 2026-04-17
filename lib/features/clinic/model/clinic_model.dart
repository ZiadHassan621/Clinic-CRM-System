class ClinicModel {
  final String id;
  final String name;
  final int isActive;

  ClinicModel({required this.id, required this.name, required this.isActive});

  factory ClinicModel.fromMap(Map<String, dynamic> map) {
    return ClinicModel(
      id: map['id'],
      name: map['name'],
      isActive: map['is_active'],
    );
  }

  Map<String, dynamic> toMap() {
    return {'id': id, 'name': name, 'is_active': isActive};
  }
}
