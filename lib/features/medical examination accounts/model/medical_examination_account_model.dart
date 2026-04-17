class MedicalExaminationAccountModel {
  final String invoiceNo;
  final double amount;
  final double medicalExaminationShare;
  final String createdAt;
  final String patientName;
  final String testName;

  MedicalExaminationAccountModel({
    required this.invoiceNo,
    required this.amount,
    required this.medicalExaminationShare,
    required this.createdAt,
    required this.patientName,
    required this.testName,
  });

  factory MedicalExaminationAccountModel.fromMap(Map<String, dynamic> map) {
    return MedicalExaminationAccountModel(
      invoiceNo: map['invoice_no']?.toString() ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      medicalExaminationShare:
          (map['medical_examination_share'] as num?)?.toDouble() ?? 0.0,
      createdAt: map['created_at']?.toString() ?? '',
      patientName: map['patient_name']?.toString() ?? '',
      testName: map['test_name']?.toString() ?? '',
    );
  }
}
