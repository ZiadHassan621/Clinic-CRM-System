import 'package:clinic_erp_system_v3/core/database/database_helper.dart';
import 'package:clinic_erp_system_v3/features/user/model/user_model.dart';

class UserRepo {
  UserRepo._();
  static final UserRepo instance = UserRepo._();

  Future<List<UserModel>> getAllUsers() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query('users');

    return result.map((e) => UserModel.fromMap(e)).toList();
  }

  Future<void> createUser(UserModel userModel) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert('users', userModel.toMap());
  }

  Future<void> deleteUser(String id) async {
    final db = await DatabaseHelper.instance.database;

    await db.delete('users', where: 'id = ?', whereArgs: [id]);
  }
}
