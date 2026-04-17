import 'package:clinic_erp_system_v3/core/database/database_helper.dart';
import 'package:clinic_erp_system_v3/features/doctor/model/doctor_model.dart';

class DoctorRepo {
  DoctorRepo._();
  static final DoctorRepo instance = DoctorRepo._();
  Future<List<DoctorModel>> getAllUnactiveDoctors() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query(
      'doctors',
      where: 'is_active = ?',
      whereArgs: [0],
    );
    return result.map((e) => DoctorModel.fromMap(e)).toList();
  }

  Future<List<DoctorModel>> getAllDoctors() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query(
      'doctors',
      where: 'is_active = ?',
      whereArgs: [1],
    );
    return result.map((e) => DoctorModel.fromMap(e)).toList();
  }

  Future<void> createDoctor(DoctorModel doctorModel) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert('doctors', doctorModel.toMap());
  }

  Future<void> updateDoctor(DoctorModel doctorModel) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'doctors',
      doctorModel.toMap(),
      where: 'id = ?',
      whereArgs: [doctorModel.id],
    );
  }

  Future<void> deleteDoctor(String id) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'doctors',
      {'is_active': 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
