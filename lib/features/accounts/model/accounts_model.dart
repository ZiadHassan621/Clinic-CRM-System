class AccountsModel {
  final String id;
  final String invoiceNo;
  final String patientName;
  final String doctorName;
  final String clinicName;
  final String nurseName;
  final String serviceName;
  final double amount;
  final String createdAt;
  final String type;

  AccountsModel({
    required this.id,
    required this.invoiceNo,
    required this.patientName,
    required this.doctorName,
    required this.clinicName,
    required this.nurseName,
    required this.serviceName,
    required this.amount,
    required this.createdAt,
    required this.type,
  });

  factory AccountsModel.fromMap(Map<String, dynamic> map) {
    return AccountsModel(
      id: map['id']?.toString() ?? '',
      invoiceNo: map['invoice_no']?.toString() ?? '',
      patientName: map['patient_name']?.toString() ?? '',
      doctorName: map['doctor_name']?.toString() ?? '',
      clinicName: map['clinic_name']?.toString() ?? '',
      nurseName: map['nurse_name']?.toString() ?? '',
      serviceName: map['service_name']?.toString() ?? '',
      amount: map['amount'] == null ? 0.0 : (map['amount'] as num).toDouble(),
      createdAt: map['created_at']?.toString() ?? '',
      type: map['type']?.toString() ?? '',
    );
  }
}
