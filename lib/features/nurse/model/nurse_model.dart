class NurseModel {
  final String id;
  final String name;
  final int isActive;

  NurseModel({required this.id, required this.name, required this.isActive});

  factory NurseModel.fromMap(Map<String, dynamic> map) {
    return NurseModel(
      id: map['id'],
      name: map['name'],
      isActive: map['is_active'],
    );
  }

  Map<String, dynamic> toMap() {
    return {'id': id, 'name': name, 'is_active': isActive};
  }
}
