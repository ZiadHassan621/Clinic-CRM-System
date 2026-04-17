class UserModel {
  final String id;
  final String name;
  final String password;
  final String role;

  UserModel({
    required this.id,
    required this.name,
    required this.password,
    required this.role,
  });

  // ✅ Convert Map -> UserModel
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'],
      name: map['name'],
      password: map['password'],
      role: map['role'],
    );
  }

  // ✅ Convert UserModel -> Map
  Map<String, dynamic> toMap() {
    return {'id': id, 'name': name, 'password': password, 'role': role};
  }
}
