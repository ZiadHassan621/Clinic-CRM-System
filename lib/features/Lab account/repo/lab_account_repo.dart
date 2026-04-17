import 'package:clinic_erp_system_v3/core/database/database_helper.dart';
import 'package:clinic_erp_system_v3/features/Lab%20account/model/lab_account_model.dart';

class LabAccountItemModel {
  final String testName;
  final double price;
  final double labPercent;
  final double share;

  LabAccountItemModel({
    required this.testName,
    required this.price,
    required this.labPercent,
    required this.share,
  });

  factory LabAccountItemModel.fromMap(Map<String, dynamic> map) {
    final price = (map['price'] as num?)?.toDouble() ?? 0.0;
    final percent = (map['lab_percent'] as num?)?.toDouble() ?? 0.0;
    return LabAccountItemModel(
      testName: map['test_name']?.toString() ?? '',
      price: price,
      labPercent: percent,
      share: price * percent / 100,
    );
  }
}

// ── repo ───────────────────────────────────────────────────────────────────
class LabAccountsRepo {
  LabAccountsRepo._();
  static final LabAccountsRepo instance = LabAccountsRepo._();

  /// One row per invoice with SUM lab share across all items.
  Future<List<LabAccountModel>> getAllLabAccounts() async {
    final db = await DatabaseHelper.instance.database;

    final result = await db.rawQuery('''
SELECT
  invoices.invoice_no,
  invoices.patient_name,
  items.test_name AS lab_name,
  '' AS expense_name,
  invoices.amount,
  invoices.created_at,
  SUM(
    items.price * items.lab_percent / 100
  ) AS lab_share
FROM labinvoices AS invoices
LEFT JOIN labinvoice_items AS items
  ON invoices.id = items.invoice_id
GROUP BY invoices.id

UNION ALL

-- ✅ Lab Expenses
SELECT
  labexpensesinvoices.invoice_no,
  '' AS patient_name,
  labexpensesinvoices.lab_name AS lab_name,
  labexpensesinvoices.name AS expense_name,
  labexpensesinvoices.price AS amount,
  labexpensesinvoices.created_at,
  -(labexpensesinvoices.price * labexpensesinvoices.lab_percent / 100.0) AS lab_share
FROM labexpensesinvoices

ORDER BY created_at DESC

''');

    return result.map((e) => LabAccountModel.fromMap(e)).toList();
  }

  /// All individual item rows for a specific invoice number.
  Future<List<LabAccountItemModel>> getItemsByInvoiceNo(
    String invoiceNo,
  ) async {
    final db = await DatabaseHelper.instance.database;

    final result = await db.rawQuery(
      '''
SELECT
  items.test_name,
  items.price,
  items.lab_percent
FROM labinvoice_items AS items
INNER JOIN labinvoices AS invoices
  ON invoices.id = items.invoice_id
WHERE invoices.invoice_no = ?
ORDER BY items.rowid ASC
''',
      [invoiceNo],
    );

    return result.map((e) => LabAccountItemModel.fromMap(e)).toList();
  }
}
