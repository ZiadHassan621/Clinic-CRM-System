import 'package:clinic_erp_system_v3/core/database/database_helper.dart';
import 'package:clinic_erp_system_v3/features/serviceInvoice/model/service_invoice_model.dart';

class ServiceInvoiceRepo {
  ServiceInvoiceRepo._();
  static final ServiceInvoiceRepo instance = ServiceInvoiceRepo._();

  Future<List<ServiceInvoiceModel>> getAllServiceInvoices() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query('serviceinvoices');

    return result.map((e) => ServiceInvoiceModel.fromMap(e)).toList();
  }

  Future<void> createServiceInvoice(
    ServiceInvoiceModel serviceInvoiceModel,
  ) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert('serviceinvoices', serviceInvoiceModel.toMap());
  }

  // In ServiceInvoiceRepo
  Future<void> updateServiceInvoice(ServiceInvoiceModel model) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'serviceinvoices',
      model.toMap(),
      where: 'id = ?',
      whereArgs: [model.id],
    );
  }

  Future<void> deleteServiceInvoice(String id) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete('serviceinvoices', where: 'id = ?', whereArgs: [id]);
  }
}
