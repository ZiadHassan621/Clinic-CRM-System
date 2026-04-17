import 'package:clinic_erp_system_v3/core/database/database_helper.dart';
import 'package:clinic_erp_system_v3/features/session%20logs/model/session_log_model.dart';

class SessionLogRepo {
  SessionLogRepo._();
  static final SessionLogRepo instance = SessionLogRepo._();

  Future<List<SessionLogModel>> getLogsByPackage(String packageId) async {
    final db = await DatabaseHelper.instance.database;

    final result = await db.query(
      'session_logs',
      where: 'package_id = ?',
      whereArgs: [packageId],
      orderBy: 'session_date DESC',
    );

    return result.map((e) => SessionLogModel.fromMap(e)).toList();
  }

  Future<void> createSessionLog(SessionLogModel model) async {
    final db = await DatabaseHelper.instance.database;

    await db.insert('session_logs', model.toMap());
  }

  Future<void> deleteSessionLog(String id) async {
    final db = await DatabaseHelper.instance.database;

    await db.delete('session_logs', where: 'id = ?', whereArgs: [id]);
  }
}
