// import 'package:clinic_erp_system_v3/core/database/database_helper.dart';
// import '../model/down_payment_model.dart';

// class DownPaymentRepo {
//   DownPaymentRepo._();
//   static final DownPaymentRepo instance = DownPaymentRepo._();

//   Future<void> createDownPayment(DownPaymentModel model) async {
//     final db = await DatabaseHelper.instance.database;
//     await db.insert('service_down_payments', model.toMap());
//   }

//   Future<List<DownPaymentModel>> getPatientDownPayments({
//     required String serviceId,
//     required String patientName,
//   }) async {
//     final db = await DatabaseHelper.instance.database;

//     final result = await db.query(
//       'service_down_payments',
//       where: 'service_id = ? AND patient_name = ? AND remaining_amount > 0',
//       whereArgs: [serviceId, patientName],
//       orderBy: 'created_at ASC',
//     );

//     return result.map((e) => DownPaymentModel.fromMap(e)).toList();
//   }
// }
