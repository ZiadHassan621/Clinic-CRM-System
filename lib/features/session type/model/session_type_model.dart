class SessionTypeModel {
  final String id;
  final String name;
  final int isActive;

  SessionTypeModel({
    required this.id,
    required this.name,
    required this.isActive,
  });

  factory SessionTypeModel.fromMap(Map<String, dynamic> map) {
    return SessionTypeModel(
      id: map['id'],
      name: map['name'],
      isActive: map['is_active'],
    );
  }

  Map<String, dynamic> toMap() {
    return {'id': id, 'name': name, 'is_active': isActive};
  }
}
