import 'package:clinic_erp_system_v3/core/database/database_helper.dart';
import 'package:clinic_erp_system_v3/features/medical%20examinations/model/medical_examination_model.dart';

class MedicalExaminationRepo {
  MedicalExaminationRepo._();
  static final MedicalExaminationRepo instance = MedicalExaminationRepo._();

  /// ✅ Get All Medical Examinations
  Future<List<MedicalExaminationModel>> getAllExaminations() async {
    final db = await DatabaseHelper.instance.database;

    final result = await db.query('medicalexaminations', orderBy: 'name ASC');

    return result.map((e) => MedicalExaminationModel.fromMap(e)).toList();
  }

  Future<List<MedicalExaminationModel>>
  getAllUnactiveMedicalExamination() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query(
      'medicalexaminations',
      where: 'is_active = ?',
      whereArgs: [0],
    );
    return result.map((e) => MedicalExaminationModel.fromMap(e)).toList();
  }

  /// ✅ Get Only Active Examinations
  Future<List<MedicalExaminationModel>> getActiveExaminations() async {
    final db = await DatabaseHelper.instance.database;

    final result = await db.query(
      'medicalexaminations',
      where: 'is_active = ?',
      whereArgs: [1],
      orderBy: 'name ASC',
    );

    return result.map((e) => MedicalExaminationModel.fromMap(e)).toList();
  }

  /// ✅ Create Examination
  Future<void> createExamination(MedicalExaminationModel model) async {
    final db = await DatabaseHelper.instance.database;

    await db.insert('medicalexaminations', model.toMap());
  }

  /// ✅ Update Examination
  Future<void> updateExamination(MedicalExaminationModel model) async {
    final db = await DatabaseHelper.instance.database;

    await db.update(
      'medicalexaminations',
      model.toMap(),
      where: 'id = ?',
      whereArgs: [model.id],
    );
  }

  /// ✅ Delete Examination
  Future<void> deleteExamination(String id) async {
    final db = await DatabaseHelper.instance.database;

    await db.delete('medicalexaminations', where: 'id = ?', whereArgs: [id]);
  }
}
