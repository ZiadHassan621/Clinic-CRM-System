import 'package:clinic_erp_system_v3/core/database/database_helper.dart';
import 'package:clinic_erp_system_v3/features/medical%20examination%20invoice/model/medical_examination_invoice_item_model.dart';
import 'package:clinic_erp_system_v3/features/medical%20examination%20invoice/model/medical_examination_invoice_model.dart';

class MedicalExaminationInvoiceRepo {
  MedicalExaminationInvoiceRepo._();
  static final MedicalExaminationInvoiceRepo instance =
      MedicalExaminationInvoiceRepo._();

  /// ✅ Get All Invoices
  Future<List<MedicalExaminationInvoiceModel>> getAllInvoices() async {
    final db = await DatabaseHelper.instance.database;

    final result = await db.query(
      'medicalexaminationinvoices',
      orderBy: 'created_at DESC',
    );

    return result
        .map((e) => MedicalExaminationInvoiceModel.fromMap(e))
        .toList();
  }

  /// ✅ Get Invoice Items
  Future<List<MedicalExaminationInvoiceItemModel>> getInvoiceItems(
    String invoiceId,
  ) async {
    final db = await DatabaseHelper.instance.database;

    final result = await db.query(
      'medicalexaminationinvoice_items',
      where: 'invoice_id = ?',
      whereArgs: [invoiceId],
    );

    return result
        .map((e) => MedicalExaminationInvoiceItemModel.fromMap(e))
        .toList();
  }

  /// ✅ Create Invoice With Multiple Items (Transaction Safe)
  Future<void> createInvoiceWithItems({
    required MedicalExaminationInvoiceModel invoice,
    required List<MedicalExaminationInvoiceItemModel> items,
  }) async {
    final db = await DatabaseHelper.instance.database;

    await db.transaction((txn) async {
      await txn.insert('medicalexaminationinvoices', invoice.toMap());

      for (var item in items) {
        await txn.insert('medicalexaminationinvoice_items', item.toMap());
      }
    });
  }

  /// ✅ Delete Invoice + Items
  Future<void> deleteInvoice(String invoiceId) async {
    final db = await DatabaseHelper.instance.database;

    await db.transaction((txn) async {
      await txn.delete(
        'medicalexaminationinvoice_items',
        where: 'invoice_id = ?',
        whereArgs: [invoiceId],
      );

      await txn.delete(
        'medicalexaminationinvoices',
        where: 'id = ?',
        whereArgs: [invoiceId],
      );
    });
  }
}
