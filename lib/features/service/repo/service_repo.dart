import 'package:clinic_erp_system_v3/core/database/database_helper.dart';
import 'package:clinic_erp_system_v3/features/service/model/service_model.dart';

class ServiceRepo {
  ServiceRepo._();
  static final ServiceRepo instance = ServiceRepo._();

  Future<List<ServiceModel>> getDownpaymentService() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query(
      'services',
      where: 'allow_down_payment = ? AND is_active = ?',
      whereArgs: [1, 1],
    );
    return result.map((e) => ServiceModel.fromMap(e)).toList();
  }

  Future<List<ServiceModel>> getUnDownpaymentService() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query(
      'services',
      where: 'allow_down_payment = ? AND is_active = ?',
      whereArgs: [0, 1],
    );
    return result.map((e) => ServiceModel.fromMap(e)).toList();
  }

  Future<List<ServiceModel>> getAllUnactiveService() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query(
      'services',
      where: 'is_active = ?',
      whereArgs: [0],
    );
    return result.map((e) => ServiceModel.fromMap(e)).toList();
  }

  Future<List<ServiceModel>> getAllService() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query(
      'services',
      where: 'is_active = ?',
      whereArgs: [1],
    );
    return result.map((e) => ServiceModel.fromMap(e)).toList();
  }

  Future<void> createService(ServiceModel serviceModel) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert('services', serviceModel.toMap());
  }

  Future<void> updateService(ServiceModel serviceModel) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'services',
      serviceModel.toMap(),
      where: 'id = ?',
      whereArgs: [serviceModel.id],
    );
  }

  Future<void> deleteService(String id) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'services',
      {'is_active': 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
