class LabInvoicesModel {
  final String id;
  final String invoiceNo;
  final String patientName;
  final String? patientPhone;
  final String systemUser;
  final double totalAmount;
  final String createdAt;

  LabInvoicesModel({
    required this.id,
    required this.invoiceNo,
    required this.patientName,
    this.patientPhone,
    required this.systemUser,
    required this.totalAmount,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'invoice_no': invoiceNo,
      'patient_name': patientName,
      'patient_phone': patientPhone,
      'system_user': systemUser,
      'amount': totalAmount,
      'created_at': createdAt,
    };
  }

  factory LabInvoicesModel.fromMap(Map<String, dynamic> map) {
    return LabInvoicesModel(
      id: map['id'],
      invoiceNo: map['invoice_no'],
      patientName: map['patient_name'],
      patientPhone: map['patient_phone'],
      systemUser: map['system_user'],
      totalAmount: (map['amount'] as num).toDouble(),
      createdAt: map['created_at'],
    );
  }
}
