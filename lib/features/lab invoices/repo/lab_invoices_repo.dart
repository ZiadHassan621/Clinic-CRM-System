import 'package:clinic_erp_system_v3/core/database/database_helper.dart';
import 'package:clinic_erp_system_v3/features/lab%20invoices/model/lab_invoice_item_model.dart';
import 'package:clinic_erp_system_v3/features/lab%20invoices/model/lab_invoices_model.dart';

class LabInvoiceRepo {
  LabInvoiceRepo._();
  static final LabInvoiceRepo instance = LabInvoiceRepo._();

  /// ✅ Get All Invoices
  Future<List<LabInvoicesModel>> getAllLabInvoices() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query('labinvoices', orderBy: 'created_at DESC');

    return result.map((e) => LabInvoicesModel.fromMap(e)).toList();
  }

  /// ✅ Get Invoice Items By Invoice ID
  Future<List<LabInvoiceItemModel>> getInvoiceItems(String invoiceId) async {
    final db = await DatabaseHelper.instance.database;

    final result = await db.query(
      'labinvoice_items',
      where: 'invoice_id = ?',
      whereArgs: [invoiceId],
    );

    return result.map((e) => LabInvoiceItemModel.fromMap(e)).toList();
  }

  /// ✅ Create Invoice With Multiple Tests (Transaction Safe)
  Future<void> createLabInvoiceWithItems({
    required LabInvoicesModel invoice,
    required List<LabInvoiceItemModel> items,
  }) async {
    final db = await DatabaseHelper.instance.database;

    await db.transaction((txn) async {
      // Insert invoice
      await txn.insert('labinvoices', invoice.toMap());

      // Insert all items
      for (var item in items) {
        await txn.insert('labinvoice_items', item.toMap());
      }
    });
  }

  /// ✅ Delete Invoice (and its items)
  Future<void> deleteLabInvoice(String invoiceId) async {
    final db = await DatabaseHelper.instance.database;

    await db.transaction((txn) async {
      await txn.delete(
        'labinvoice_items',
        where: 'invoice_id = ?',
        whereArgs: [invoiceId],
      );

      await txn.delete('labinvoices', where: 'id = ?', whereArgs: [invoiceId]);
    });
  }
}
