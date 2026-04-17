import 'package:clinic_erp_system_v3/core/database/database_helper.dart';
import 'package:clinic_erp_system_v3/features/doctorInvoice/model/doctor_invoice_model.dart';

class DoctorInvoiceRepo {
  DoctorInvoiceRepo._();
  static final DoctorInvoiceRepo instance = DoctorInvoiceRepo._();

  Future<List<DoctorInvoiceModel>> getAllDoctorInvoices() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query('doctorinvoices');

    return result.map((e) => DoctorInvoiceModel.fromMap(e)).toList();
  }

  Future<void> createDoctorInvoice(
    DoctorInvoiceModel doctorInvoiceModel,
  ) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert('doctorinvoices', doctorInvoiceModel.toMap());
  }

  Future<void> deleteDoctorInvoice(String id) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete('doctorinvoices', where: 'id = ?', whereArgs: [id]);
  }
}
