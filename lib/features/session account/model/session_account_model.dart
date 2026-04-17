class SessionAccountModel {
  final String id;
  final String invoiceNo;
  final String patientName;
  final String doctorName;
  final String sessionType;
  final double amount;
  final String createdAt;
  final String type;

  SessionAccountModel({
    required this.id,
    required this.invoiceNo,
    required this.patientName,
    required this.doctorName,
    required this.sessionType,
    required this.amount,
    required this.createdAt,
    required this.type,
  });

  factory SessionAccountModel.fromMap(Map<String, dynamic> map) {
    return SessionAccountModel(
      id: map['id']?.toString() ?? '',
      invoiceNo: map['invoice_no']?.toString() ?? '',
      patientName: map['patient_name']?.toString() ?? '',
      doctorName: map['doctor_name']?.toString() ?? '',
      sessionType: map['session_type']?.toString() ?? '',
      amount: map['amount'] == null ? 0.0 : (map['amount'] as num).toDouble(),
      createdAt: map['created_at']?.toString() ?? '',
      type: map['type']?.toString() ?? '',
    );
  }
}
