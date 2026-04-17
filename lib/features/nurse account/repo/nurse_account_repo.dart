import 'package:clinic_erp_system_v3/core/database/database_helper.dart';
import 'package:clinic_erp_system_v3/features/nurse%20account/model/nurse_account_model.dart';

class NurseAccountRepo {
  NurseAccountRepo._();
  static final NurseAccountRepo instance = NurseAccountRepo._();

  Future<List<NurseAccountModel>> getAllNurseAccounts() async {
    final db = await DatabaseHelper.instance.database;

    final result = await db.rawQuery('''

SELECT
  serviceinvoices.invoice_no  AS invoice_no,
  serviceinvoices.amount      AS amount,
  serviceinvoices.created_at  AS created_at,
  (serviceinvoices.amount * serviceinvoices.service_percent / 100.0) AS nurse_share,
  services.name AS service_name,
  nurses.name AS nurse_name
FROM serviceinvoices
INNER JOIN nurses ON nurses.id = serviceinvoices.nurse_id
INNER JOIN services ON services.id = serviceinvoices.service_id

ORDER BY created_at DESC
''');

    return result.map((e) => NurseAccountModel.fromMap(e)).toList();
  }
}
