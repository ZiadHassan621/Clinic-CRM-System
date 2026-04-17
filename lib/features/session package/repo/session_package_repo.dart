import 'package:clinic_erp_system_v3/core/database/database_helper.dart';
import 'package:clinic_erp_system_v3/features/session%20package/model/session_package_model.dart';

class SessionPackageRepo {
  SessionPackageRepo._();
  static final SessionPackageRepo instance = SessionPackageRepo._();

  /// ✅ Get All Packages
  Future<List<SessionPackageModel>> getAllPackages() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query(
      'session_packages',
      orderBy: 'created_at DESC',
    );

    return result.map((e) => SessionPackageModel.fromMap(e)).toList();
  }

  /// ✅ Get Packages By Clinic
  Future<List<SessionPackageModel>> getPackagesByClinic(String clinicId) async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query(
      'session_packages',
      where: 'clinic_id = ?',
      whereArgs: [clinicId],
      orderBy: 'created_at DESC',
    );

    return result.map((e) => SessionPackageModel.fromMap(e)).toList();
  }

  /// ✅ Get Packages By Doctor
  Future<List<SessionPackageModel>> getPackagesByDoctor(String doctorId) async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query(
      'session_packages',
      where: 'doctor_id = ?',
      whereArgs: [doctorId],
      orderBy: 'created_at DESC',
    );

    return result.map((e) => SessionPackageModel.fromMap(e)).toList();
  }

  /// ✅ Get Single Package
  Future<SessionPackageModel?> getPackageById(String id) async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query(
      'session_packages',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (result.isNotEmpty) {
      return SessionPackageModel.fromMap(result.first);
    }
    return null;
  }

  /// ✅ Create Package (Create Invoice)
  Future<void> createPackage(SessionPackageModel model) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert('session_packages', model.toMap());
  }

  /// ✅ Update Package
  Future<void> updatePackage(SessionPackageModel model) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'session_packages',
      model.toMap(),
      where: 'id = ?',
      whereArgs: [model.id],
    );
  }

  /// ✅ Delete Package (Hard Delete)
  Future<void> deletePackage(String id) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete('session_packages', where: 'id = ?', whereArgs: [id]);
  }

  /// ✅ Increment Used Session
  Future<void> incrementUsedSession(String packageId) async {
    final db = await DatabaseHelper.instance.database;
    await db.rawUpdate(
      '''
      UPDATE session_packages
      SET 
        used_sessions = used_sessions + 1,
        remaining_sessions = remaining_sessions - 1
      WHERE id = ? AND remaining_sessions > 0
    ''',
      [packageId],
    );
  }
}
