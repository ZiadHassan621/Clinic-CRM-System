class DoctorAccountModel {
  final String invoiceNo;
  final double amount;
  final double doctorShare;
  final String createdAt;
  final String doctorName;
  final String? clinicName;
  final String? serviceName;

  DoctorAccountModel({
    required this.invoiceNo,
    required this.amount,
    required this.doctorShare,
    required this.createdAt,
    required this.doctorName,
    this.clinicName,
    this.serviceName,
  });

  factory DoctorAccountModel.fromMap(Map<String, dynamic> map) {
    return DoctorAccountModel(
      invoiceNo: map['invoice_no'] as String? ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      doctorShare: (map['doctor_share'] as num?)?.toDouble() ?? 0.0,
      createdAt: map['created_at'] as String? ?? '',
      doctorName: map['doctor_name'] as String? ?? 'غير محدد',
      clinicName: map['clinic_name'] as String?,
      serviceName: map['service_name'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'invoice_no': invoiceNo,
      'amount': amount,
      'doctor_share': doctorShare,
      'created_at': createdAt,
      'doctor_name': doctorName,
      'clinic_name': clinicName,
      'service_name': serviceName,
    };
  }
}
