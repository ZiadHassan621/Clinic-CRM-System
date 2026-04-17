import 'package:clinic_erp_system_v3/core/database/database_helper.dart';
import 'package:clinic_erp_system_v3/features/medical%20examination%20accounts/model/medical_examination_account_model.dart';

// ── item model ─────────────────────────────────────────────────────────────
class MedicalExaminationAccountItemModel {
  final String testName;
  final double price;
  final double medicalExaminationPercent;
  final double share;

  MedicalExaminationAccountItemModel({
    required this.testName,
    required this.price,
    required this.medicalExaminationPercent,
    required this.share,
  });

  factory MedicalExaminationAccountItemModel.fromMap(Map<String, dynamic> map) {
    final price = (map['price'] as num?)?.toDouble() ?? 0.0;
    final percent =
        (map['medical_examination_percent'] as num?)?.toDouble() ?? 0.0;
    return MedicalExaminationAccountItemModel(
      testName: map['test_name']?.toString() ?? '',
      price: price,
      medicalExaminationPercent: percent,
      share: price * percent / 100,
    );
  }
}

// ── repo ───────────────────────────────────────────────────────────────────
class MedicalExaminationAccountsRepo {
  MedicalExaminationAccountsRepo._();
  static final MedicalExaminationAccountsRepo instance =
      MedicalExaminationAccountsRepo._();

  /// One row per invoice with SUM share across all items.
  Future<List<MedicalExaminationAccountModel>>
  getAllMedicalExaminationAccounts() async {
    final db = await DatabaseHelper.instance.database;

    final result = await db.rawQuery('''
SELECT
  invoices.invoice_no,
  invoices.patient_name,
  invoices.amount,
  invoices.created_at,
  items.test_name,
  SUM(
    items.price * items.medical_examination_percent / 100
  ) AS medical_examination_share
FROM medicalexaminationinvoices AS invoices
LEFT JOIN medicalexaminationinvoice_items AS items
  ON invoices.id = items.invoice_id
GROUP BY invoices.id
ORDER BY invoices.created_at DESC
''');

    return result
        .map((e) => MedicalExaminationAccountModel.fromMap(e))
        .toList();
  }

  /// All individual item rows for a specific invoice number.
  Future<List<MedicalExaminationAccountItemModel>> getItemsByInvoiceNo(
    String invoiceNo,
  ) async {
    final db = await DatabaseHelper.instance.database;

    final result = await db.rawQuery(
      '''
SELECT
  items.test_name,
  items.price,
  items.medical_examination_percent
FROM medicalexaminationinvoice_items AS items
INNER JOIN medicalexaminationinvoices AS invoices
  ON invoices.id = items.invoice_id
WHERE invoices.invoice_no = ?
ORDER BY items.rowid ASC
''',
      [invoiceNo],
    );

    return result
        .map((e) => MedicalExaminationAccountItemModel.fromMap(e))
        .toList();
  }
}
