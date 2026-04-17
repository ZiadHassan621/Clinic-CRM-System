import 'package:clinic_erp_system_v3/core/database/database_helper.dart';
import 'package:clinic_erp_system_v3/features/lab%20expenses%20invoice/model/lab_expenses_invoice_model.dart';

class LabExpensesInvoiceRepo {
  LabExpensesInvoiceRepo._();
  static final LabExpensesInvoiceRepo instance = LabExpensesInvoiceRepo._();

  Future<List<LabExpensesInvoiceModel>> getAllLabExpensesInvoices() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query('labexpensesinvoices');

    return result.map((e) => LabExpensesInvoiceModel.fromMap(e)).toList();
  }

  Future<void> createLabExpensesInvoice(
    LabExpensesInvoiceModel labExpensesInvoiceModel,
  ) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert('labexpensesinvoices', labExpensesInvoiceModel.toMap());
  }

  Future<void> deleteLabExpensesInvoice(String id) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete('labexpensesinvoices', where: 'id = ?', whereArgs: [id]);
  }
}
