class LoginRequestModel {
  final String name;
  final String password;

  LoginRequestModel({required this.name, required this.password});

  factory LoginRequestModel.fromMap(Map<String, dynamic> map) {
    return LoginRequestModel(name: map['id'], password: map['password']);
  }

  Map<String, dynamic> toMap() {
    return {'name': name, 'password': password};
  }
}
