import 'package:clinic_erp_system_v3/core/database/database_helper.dart';
import 'package:clinic_erp_system_v3/features/nurse/model/nurse_model.dart';

class NurseRepo {
  NurseRepo._();
  static final NurseRepo instance = NurseRepo._();
  Future<List<NurseModel>> getAllUnactiveNurses() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query(
      'nurses',
      where: 'is_active = ?',
      whereArgs: [0],
    );
    return result.map((e) => NurseModel.fromMap(e)).toList();
  }

  Future<List<NurseModel>> getAllNurses() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query(
      'nurses',
      where: 'is_active = ?',
      whereArgs: [1],
    );
    return result.map((e) => NurseModel.fromMap(e)).toList();
  }

  Future<void> createNurse(NurseModel nurseModel) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert('nurses', nurseModel.toMap());
  }

  Future<void> updateNurse(NurseModel nurseModel) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'nurses',
      nurseModel.toMap(),
      where: 'id = ?',
      whereArgs: [nurseModel.id],
    );
  }

  Future<void> deleteNurse(String id) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'nurses',
      {'is_active': 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
