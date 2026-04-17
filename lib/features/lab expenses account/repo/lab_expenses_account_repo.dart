import 'package:clinic_erp_system_v3/core/database/database_helper.dart';
import 'package:clinic_erp_system_v3/features/lab%20expenses%20account/model/lab_expenses_account_model.dart';

class LabExpensesAccountRepo {
  LabExpensesAccountRepo._();
  static final LabExpensesAccountRepo instance = LabExpensesAccountRepo._();

  Future<List<LabExpensesAccountModel>> getAllLabExpensesAccounts() async {
    final db = await DatabaseHelper.instance.database;

    final result = await db.rawQuery('''
SELECT 
labexpensesinvoices.invoice_no  AS invoice_no,
  labexpensesinvoices.name  AS name,
  labexpensesinvoices.note  AS note,
  labexpensesinvoices.price      AS price,
  labexpensesinvoices.created_at  AS created_at,
  labexpensesinvoices.clinic_percent AS clinic_percent,
  labexpensesinvoices.lab_percent AS lab_percent,
  (labexpensesinvoices.price * labexpensesinvoices.clinic_percent / 100.0) AS clinic_share,
  (labexpensesinvoices.price * labexpensesinvoices.lab_percent / 100.0) AS lab_share
FROM labexpensesinvoices
ORDER BY created_at DESC
''');
    return result.map((e) => LabExpensesAccountModel.fromMap(e)).toList();
  }
}
