import 'package:clinic_erp_system_v3/core/database/database_helper.dart';
import 'package:clinic_erp_system_v3/features/session%20account/model/session_account_model.dart';

class SessionAccountRepo {
  SessionAccountRepo._();
  static final SessionAccountRepo instance = SessionAccountRepo._();

  Future<List<SessionAccountModel>> getAllSessionAccounts() async {
    final db = await DatabaseHelper.instance.database;

    final result = await db.rawQuery('''
    
    -- ✅ Session Packages
    SELECT
      session_packages.id,
      session_packages.invoice_no,
      session_packages.patient_name,
      doctors.name AS doctor_name,
      session_packages.session_type,
      session_packages.total_amount AS amount,
      session_packages.created_at,
      'package' AS type
    FROM session_packages
    INNER JOIN doctors ON doctors.id = session_packages.doctor_id

    ORDER BY created_at DESC
    
    ''');

    return result.map((e) => SessionAccountModel.fromMap(e)).toList();
  }
}
