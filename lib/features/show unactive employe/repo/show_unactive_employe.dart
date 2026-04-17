import 'package:clinic_erp_system_v3/core/database/database_helper.dart';

class ShowUnactiveEmploye {
  ShowUnactiveEmploye._();
  static final ShowUnactiveEmploye instance = ShowUnactiveEmploye._();
  // DoctorRepo
  Future<void> reactivateDoctor(String id) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'doctors',
      {'is_active': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> reactivateClinic(String id) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'clinics',
      {'is_active': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // NurseRepo
  Future<void> reactivateNurse(String id) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'nurses',
      {'is_active': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ServiceRepo
  Future<void> reactivateService(String id) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'services',
      {'is_active': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> reactivateSessionType(String id) async {
    final db = await DatabaseHelper.instance.database;

    await db.update(
      'session_types',
      {'is_active': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> reactivateMedicalExamination(String id) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'medicalexaminations',
      {'is_active': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> reactivateLab(String id) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'labtests',
      {'is_active': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
