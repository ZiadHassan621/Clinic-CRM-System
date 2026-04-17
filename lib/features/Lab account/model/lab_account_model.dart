class LabAccountModel {
  final String invoiceNo;
  final double amount;
  final double labShare;
  final String createdAt;
  final String patientName;
  final String expenseName;
  final String labName;

  LabAccountModel({
    required this.invoiceNo,
    required this.amount,
    required this.labShare,
    required this.createdAt,
    required this.patientName,
    required this.expenseName,
    required this.labName,
  });

  factory LabAccountModel.fromMap(Map<String, dynamic> map) {
    return LabAccountModel(
      invoiceNo: map['invoice_no']?.toString() ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      labShare: (map['lab_share'] as num?)?.toDouble() ?? 0.0,
      createdAt: map['created_at']?.toString() ?? '',
      patientName: map['patient_name']?.toString() ?? '',
      expenseName: map['expense_name'],
      labName: map['lab_name'],
    );
  }
}
