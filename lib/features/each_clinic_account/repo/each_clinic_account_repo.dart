import 'package:clinic_erp_system_v3/core/database/database_helper.dart';
import 'package:clinic_erp_system_v3/features/each_clinic_account/model/each_clinic_account_model.dart';

class EachClinicAccountRepo {
  EachClinicAccountRepo._();
  static final EachClinicAccountRepo instance = EachClinicAccountRepo._();

  Future<List<EachClinicAccountModel>> getAllEachClinicAccounts() async {
    final db = await DatabaseHelper.instance.database;

    final result = await db.rawQuery('''
      SELECT 
        clinics.id,
        clinics.name,
        DATE(all_invoices.created_at) as created_at,
        SUM(all_invoices.amount) as total_amount
      FROM (
      
          -- ✅ Doctor Invoices
          SELECT clinic_id, amount, created_at 
          FROM doctorinvoices
          
          UNION ALL
          
          -- ✅ Service Invoices
          SELECT doctors.clinic_id, serviceinvoices.amount, serviceinvoices.created_at
          FROM serviceinvoices
          JOIN doctors ON serviceinvoices.doctor_id = doctors.id
          
          UNION ALL
          
          -- ✅ Down Payment — each payment log entry
          SELECT doctors.clinic_id, dpp.amount, dpp.payment_date as created_at
          FROM down_payment_payments AS dpp
          LEFT JOIN down_payment_invoices AS dpi ON dpi.id = dpp.invoice_id
          LEFT JOIN doctors ON doctors.id = dpi.doctor_id
          
          UNION ALL
          
          -- ✅ Session Packages
          SELECT clinic_id, total_amount as amount, created_at
          FROM session_packages
          
      ) as all_invoices
      
      JOIN clinics ON clinics.id = all_invoices.clinic_id
      
      GROUP BY clinics.id, DATE(all_invoices.created_at)
      ORDER BY DATE(all_invoices.created_at) DESC
    ''');

    return result.map((e) => EachClinicAccountModel.fromMap(e)).toList();
  }
}
