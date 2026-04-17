class ClinicAccountModel {
  final String invoiceNo;
  final double amount;
  final String createdAt;
  final double clinicShare;

  ClinicAccountModel({
    required this.invoiceNo,
    required this.amount,
    required this.clinicShare,
    required this.createdAt,
  });

  factory ClinicAccountModel.fromMap(Map<String, dynamic> map) {
    return ClinicAccountModel(
      invoiceNo: map['invoice_no']?.toString() ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      clinicShare: (map['clinic_share'] as num?)?.toDouble() ?? 0.0,
      createdAt: map['created_at']?.toString() ?? '',
    );
  }
}
