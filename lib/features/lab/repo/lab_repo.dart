import 'package:clinic_erp_system_v3/core/database/database_helper.dart';
import 'package:clinic_erp_system_v3/features/lab/model/lab_model.dart';

class LabRepo {
  LabRepo._();
  static final LabRepo instance = LabRepo._();

  Future<List<LabModel>> getAllLab() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query(
      'labtests',
      where: 'is_active = ?',
      whereArgs: [1],
    );
    return result.map((e) => LabModel.fromMap(e)).toList();
  }

  Future<List<LabModel>> getAllUnactiveLab() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query(
      'labtests',
      where: 'is_active = ?',
      whereArgs: [0],
    );
    return result.map((e) => LabModel.fromMap(e)).toList();
  }

  Future<void> createLabtests(LabModel labModel) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert('labtests', labModel.toMap());
  }

  Future<void> updateLabtests(LabModel labModel) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'labtests',
      labModel.toMap(),
      where: 'id = ?',
      whereArgs: [labModel.id],
    );
  }

  Future<void> deleteLabtests(String id) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'labtests',
      {'is_active': 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
