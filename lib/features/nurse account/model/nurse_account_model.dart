class NurseAccountModel {
  final String invoiceNo;
  final double amount;
  final double nurseShare;
  final String createdAt;
  final String nurseName;
  final String serviceName;

  NurseAccountModel({
    required this.invoiceNo,
    required this.amount,
    required this.nurseShare,
    required this.createdAt,
    required this.nurseName,
    required this.serviceName,
  });

  factory NurseAccountModel.fromMap(Map<String, dynamic> map) {
    return NurseAccountModel(
      invoiceNo: map['invoice_no'] as String? ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      nurseShare: (map['nurse_share'] as num?)?.toDouble() ?? 0.0,
      createdAt: map['created_at'] as String? ?? '',
      nurseName: map['nurse_name'] as String? ?? 'غير محدد',
      serviceName: map['service_name'] as String? ?? 'غير محدد',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'invoice_no': invoiceNo,
      'amount': amount,
      'nurse_share': nurseShare,
      'created_at': createdAt,
      'nurse_name': nurseName,
    };
  }
}
