class MedicalExaminationInvoiceModel {
  final String id;
  final String invoiceNo;
  final String patientName;
  final String? patientPhone;
  final String systemUser;
  final double amount;
  final String createdAt;

  MedicalExaminationInvoiceModel({
    required this.id,
    required this.invoiceNo,
    required this.patientName,
    this.patientPhone,
    required this.systemUser,
    required this.amount,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'invoice_no': invoiceNo,
      'patient_name': patientName,
      'patient_phone': patientPhone,
      'system_user': systemUser,
      'amount': amount,
      'created_at': createdAt,
    };
  }

  factory MedicalExaminationInvoiceModel.fromMap(Map<String, dynamic> map) {
    return MedicalExaminationInvoiceModel(
      id: map['id'],
      invoiceNo: map['invoice_no'],
      patientName: map['patient_name'],
      patientPhone: map['patient_phone'],
      systemUser: map['system_user'],
      amount: (map['amount'] as num).toDouble(),
      createdAt: map['created_at'],
    );
  }
}
