import 'package:clinic_erp_system_v3/core/database/database_helper.dart';
import 'package:clinic_erp_system_v3/features/accounts/model/accounts_model.dart';

class AccountsRepo {
  AccountsRepo._();
  static final AccountsRepo instance = AccountsRepo._();

  Future<List<AccountsModel>> getAllAccounts() async {
    final db = await DatabaseHelper.instance.database;

    final result = await db.rawQuery('''
-- ✅ Doctor Invoices
SELECT
  doctorinvoices.id,
  doctorinvoices.invoice_no,
  doctorinvoices.patient_name,
  doctors.name  AS doctor_name,
  clinics.name  AS clinic_name,
  NULL          AS nurse_name,
  NULL          AS service_name,
  doctorinvoices.amount,
  doctorinvoices.created_at,
  'doctor'      AS type
FROM doctorinvoices
LEFT JOIN doctors ON doctors.id = doctorinvoices.doctor_id
LEFT JOIN clinics ON clinics.id = doctorinvoices.clinic_id

UNION ALL

-- ✅ Service Invoices
SELECT
  serviceinvoices.id,
  serviceinvoices.invoice_no,
  ''            AS patient_name,
  doctors.name  AS doctor_name,
  ''            AS clinic_name,
  nurses.name   AS nurse_name,
  services.name AS service_name,
  serviceinvoices.amount,
  serviceinvoices.created_at,
  'service'     AS type
FROM serviceinvoices
LEFT JOIN doctors  ON doctors.id  = serviceinvoices.doctor_id
LEFT JOIN services ON services.id = serviceinvoices.service_id
LEFT JOIN nurses   ON nurses.id   = serviceinvoices.nurse_id

UNION ALL

-- ✅ Down Payment — each payment log entry = one account row
--    So partial payments appear individually on their actual payment date
SELECT
  dpp.id,
  dpp.invoice_no,
  dpi.patient_name,
  doctors.name                AS doctor_name,
  ''                          AS clinic_name,
  NULL                        AS nurse_name,
  services.name               AS service_name,
  dpp.amount,
  dpp.payment_date            AS created_at,
  'down_payment'              AS type
FROM down_payment_payments      AS dpp
LEFT JOIN down_payment_invoices AS dpi    ON dpi.id      = dpp.invoice_id
LEFT JOIN doctors                         ON doctors.id  = dpi.doctor_id
LEFT JOIN services                        ON services.id = dpi.service_id

UNION ALL

-- ✅ Lab Invoices
SELECT
  labinvoices.id,
  labinvoices.invoice_no,
  labinvoices.patient_name,
  ''            AS doctor_name,
  ''            AS clinic_name,
  NULL          AS nurse_name,
  'Lab Test'    AS service_name,
  labinvoices.amount,
  labinvoices.created_at,
  'lab'         AS type
FROM labinvoices

UNION ALL

-- ✅ Medical Examination Invoices
SELECT
  medicalexaminationinvoices.id,
  medicalexaminationinvoices.invoice_no,
  medicalexaminationinvoices.patient_name,
  ''                     AS doctor_name,
  ''                     AS clinic_name,
  NULL                   AS nurse_name,
  'Medical Examination'  AS service_name,
  medicalexaminationinvoices.amount,
  medicalexaminationinvoices.created_at,
  'medical_examination'  AS type
FROM medicalexaminationinvoices

UNION ALL

-- ✅ Session Packages
SELECT
  session_packages.id,
  session_packages.invoice_no,
  session_packages.patient_name,
  doctors.name AS doctor_name,
  clinics.name AS clinic_name,
  NULL         AS nurse_name,
  session_packages.session_type AS service_name,
  session_packages.total_amount AS amount,
  session_packages.created_at,
  'session_package' AS type
FROM session_packages
LEFT JOIN doctors ON doctors.id = session_packages.doctor_id
LEFT JOIN clinics ON clinics.id = doctors.clinic_id

UNION ALL

-- ✅ Lab Expenses (subtract)
SELECT
  labexpensesinvoices.id,
  labexpensesinvoices.invoice_no,
  ''              AS patient_name,
  ''              AS doctor_name,
  ''              AS clinic_name,
  NULL            AS nurse_name,
  labexpensesinvoices.name AS service_name,
  -labexpensesinvoices.price AS amount,
  labexpensesinvoices.created_at,
  'lab_expense'   AS type
FROM labexpensesinvoices

ORDER BY created_at DESC
''');

    return result.map((e) => AccountsModel.fromMap(e)).toList();
  }
}
