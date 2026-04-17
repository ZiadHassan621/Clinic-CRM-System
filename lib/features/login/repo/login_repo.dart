import 'package:clinic_erp_system_v3/core/database/database_helper.dart';
import 'package:clinic_erp_system_v3/features/user/model/user_model.dart';

class LoginRepo {
  // Private constructor
  LoginRepo._();

  // Single instance
  static final LoginRepo instance = LoginRepo._();

  Future<UserModel?> login(String name, String password) async {
    final db = await DatabaseHelper.instance.database;

    final result = await db.query(
      'users',
      where: 'name = ? AND password = ?',
      whereArgs: [name, password],
    );

    if (result.isNotEmpty) {
      return UserModel.fromMap(result.first);
    } else {
      return null;
    }
  }
}
