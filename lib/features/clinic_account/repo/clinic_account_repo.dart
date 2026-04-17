import 'package:clinic_erp_system_v3/core/database/database_helper.dart';
import 'package:clinic_erp_system_v3/features/clinic_account/model/clinic_account_model.dart';

class ClinicAccountRepo {
  ClinicAccountRepo._();
  static final ClinicAccountRepo instance = ClinicAccountRepo._();

  Future<List<ClinicAccountModel>> getAllClinicAccounts() async {
    final db = await DatabaseHelper.instance.database;

    final result = await db.rawQuery('''

-- ✅ Doctor Invoices
SELECT 
  doctorinvoices.invoice_no AS invoice_no,
  doctorinvoices.amount AS amount,
  doctorinvoices.created_at AS created_at,
  (doctorinvoices.amount * doctorinvoices.clinic_percent / 100.0) AS clinic_share
FROM doctorinvoices

UNION ALL

-- ✅ Service Invoices
SELECT
  serviceinvoices.invoice_no AS invoice_no,  
  serviceinvoices.amount AS amount,
  serviceinvoices.created_at AS created_at,
  (serviceinvoices.amount * serviceinvoices.clinic_percent / 100.0) AS clinic_share
FROM serviceinvoices

UNION ALL

-- ✅ Down Payment — each payment log entry
SELECT
  dpp.invoice_no AS invoice_no,
  dpp.amount AS amount,
  dpp.payment_date AS created_at,
  (dpp.amount * dpp.clinic_percent / 100.0) AS clinic_share
FROM down_payment_payments AS dpp
LEFT JOIN down_payment_invoices AS dpi ON dpi.id = dpp.invoice_id
LEFT JOIN services ON services.id = dpi.service_id

UNION ALL

-- ✅ Lab Invoices
SELECT
  labinvoices.invoice_no AS invoice_no,
  labinvoices.amount AS amount,
  labinvoices.created_at AS created_at,
  SUM(labinvoice_items.price * labinvoice_items.clinic_percent / 100.0) AS clinic_share
FROM labinvoices
LEFT JOIN labinvoice_items 
ON labinvoices.id = labinvoice_items.invoice_id
GROUP BY labinvoices.id

UNION ALL

-- ✅ Medical Examination Invoices
SELECT
  medicalexaminationinvoices.invoice_no AS invoice_no,
  medicalexaminationinvoices.amount AS amount,
  medicalexaminationinvoices.created_at AS created_at,
  SUM(medicalexaminationinvoice_items.price * medicalexaminationinvoice_items.clinic_percent / 100.0) AS clinic_share
FROM medicalexaminationinvoices
LEFT JOIN medicalexaminationinvoice_items
ON medicalexaminationinvoices.id = medicalexaminationinvoice_items.invoice_id
GROUP BY medicalexaminationinvoices.id

UNION ALL

-- ✅ Lab Expenses (negative)
SELECT
  labexpensesinvoices.invoice_no AS invoice_no,
  labexpensesinvoices.price AS amount,
  labexpensesinvoices.created_at AS created_at,
  -(labexpensesinvoices.price * labexpensesinvoices.clinic_percent / 100.0) AS clinic_share
FROM labexpensesinvoices

UNION ALL

-- ✅ Session Packages
SELECT
  session_packages.invoice_no AS invoice_no,
  session_packages.total_amount AS amount,
  session_packages.created_at AS created_at,
  session_packages.clinic_share AS clinic_share
FROM session_packages

ORDER BY created_at DESC

''');
    return result.map((e) => ClinicAccountModel.fromMap(e)).toList();
  }
}
