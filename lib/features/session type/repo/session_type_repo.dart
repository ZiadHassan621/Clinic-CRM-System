import 'package:clinic_erp_system_v3/core/database/database_helper.dart';
import 'package:clinic_erp_system_v3/features/session%20type/model/session_type_model.dart';

class SessionTypeRepo {
  SessionTypeRepo._();
  static final SessionTypeRepo instance = SessionTypeRepo._();

  Future<List<SessionTypeModel>> getAllSessionTypes() async {
    final db = await DatabaseHelper.instance.database;

    final result = await db.query(
      'session_types',
      where: 'is_active = ?',
      whereArgs: [1],
    );

    return result.map((e) => SessionTypeModel.fromMap(e)).toList();
  }

  Future<List<SessionTypeModel>> getAllUnactiveSessions() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query(
      'session_types',
      where: 'is_active = ?',
      whereArgs: [0],
    );
    return result.map((e) => SessionTypeModel.fromMap(e)).toList();
  }

  Future<void> createSessionType(SessionTypeModel model) async {
    final db = await DatabaseHelper.instance.database;

    await db.insert('session_types', model.toMap());
  }

  Future<void> deleteSessionType(String id) async {
    final db = await DatabaseHelper.instance.database;

    await db.update(
      'session_types',
      {'is_active': 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
