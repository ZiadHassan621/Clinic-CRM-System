import 'package:clinic_erp_system_v3/core/database/database_helper.dart';
import 'package:clinic_erp_system_v3/features/clinic/model/clinic_model.dart';

class ClinicRepo {
  ClinicRepo._();
  static final ClinicRepo instance = ClinicRepo._();

  Future<List<ClinicModel>> getAllUnactiveClinics() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query(
      'clinics',
      where: 'is_active = ?',
      whereArgs: [0],
    );

    return result.map((e) => ClinicModel.fromMap(e)).toList();
  }

  Future<List<ClinicModel>> getAllClinics() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query(
      'clinics',
      where: 'is_active = ?',
      whereArgs: [1],
    );

    return result.map((e) => ClinicModel.fromMap(e)).toList();
  }

  Future<void> createClinic(ClinicModel clinicModel) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert('clinics', clinicModel.toMap());
  }

  Future<void> deleteClinic(String id) async {
    final db = await DatabaseHelper.instance.database;

    await db.update(
      'clinics',
      {'is_active': 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
