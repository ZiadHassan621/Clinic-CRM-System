// class DownPaymentModel {
//   final String id;
//   final String serviceId;
//   final String patientName;
//   final String? patientPhone;
//   final double totalAmount;
//   final double remainingAmount;
//   final String createdAt;

//   DownPaymentModel({
//     required this.id,
//     required this.serviceId,
//     required this.patientName,
//     this.patientPhone,
//     required this.totalAmount,
//     required this.remainingAmount,
//     required this.createdAt,
//   });

//   factory DownPaymentModel.fromMap(Map<String, dynamic> map) {
//     return DownPaymentModel(
//       id: map['id'],
//       serviceId: map['service_id'],
//       patientName: map['patient_name'],
//       patientPhone: map['patient_phone'],
//       totalAmount: (map['total_amount'] as num).toDouble(),
//       remainingAmount: (map['remaining_amount'] as num).toDouble(),
//       createdAt: map['created_at'],
//     );
//   }

//   Map<String, dynamic> toMap() {
//     return {
//       'id': id,
//       'service_id': serviceId,
//       'patient_name': patientName,
//       'patient_phone': patientPhone,
//       'total_amount': totalAmount,
//       'remaining_amount': remainingAmount,
//       'created_at': createdAt,
//     };
//   }
// }
