import 'package:clinic_erp_system_v3/core/database/database_helper.dart';
import 'package:clinic_erp_system_v3/features/doctor%20account/model/doctor_account_model.dart';

class DoctorAccountRepo {
  DoctorAccountRepo._();
  static final DoctorAccountRepo instance = DoctorAccountRepo._();

  Future<List<DoctorAccountModel>> getAllDoctorAccounts() async {
    final db = await DatabaseHelper.instance.database;

    final result = await db.rawQuery('''
SELECT 
  doctorinvoices.invoice_no   AS invoice_no,
  doctorinvoices.amount       AS amount,
  doctorinvoices.created_at   AS created_at,
  (doctorinvoices.amount * doctorinvoices.doctor_percent / 100.0) AS doctor_share,
  doctors.name AS doctor_name,
  clinics.name AS clinic_name,
  NULL AS service_name

FROM doctorinvoices
INNER JOIN doctors ON doctors.id = doctorinvoices.doctor_id
INNER JOIN clinics ON clinics.id = doctorinvoices.clinic_id


UNION ALL


SELECT
  serviceinvoices.invoice_no  AS invoice_no,
  serviceinvoices.amount      AS amount,
  serviceinvoices.created_at  AS created_at,
  (serviceinvoices.amount * serviceinvoices.service_percent / 100.0) AS doctor_share,
  doctors.name AS doctor_name,
  NULL AS clinic_name,
  services.name AS service_name

FROM serviceinvoices
INNER JOIN doctors ON doctors.id = serviceinvoices.doctor_id
INNER JOIN services ON services.id = serviceinvoices.service_id


UNION ALL


-- ✅ Down Payment — each payment log entry
SELECT
  dpp.invoice_no              AS invoice_no,
  dpp.amount                  AS amount,
  dpp.payment_date            AS created_at,
  (dpp.amount * dpp.service_percent / 100.0) AS doctor_share,
  doctors.name                AS doctor_name,
  NULL                        AS clinic_name,
  services.name               AS service_name

FROM down_payment_payments AS dpp
LEFT JOIN down_payment_invoices AS dpi ON dpi.id = dpp.invoice_id
LEFT JOIN doctors ON doctors.id = dpi.doctor_id
LEFT JOIN services ON services.id = dpi.service_id


UNION ALL


SELECT
  session_packages.invoice_no      AS invoice_no,
  session_packages.total_amount    AS amount,
  session_packages.created_at      AS created_at,
  session_packages.doctor_share    AS doctor_share,
  doctors.name                     AS doctor_name,
  clinics.name                     AS clinic_name,
  NULL AS service_name

FROM session_packages
INNER JOIN doctors ON doctors.id = session_packages.doctor_id
INNER JOIN clinics ON clinics.id = session_packages.clinic_id


ORDER BY created_at DESC
''');

    return result.map((e) => DoctorAccountModel.fromMap(e)).toList();
  }
}
