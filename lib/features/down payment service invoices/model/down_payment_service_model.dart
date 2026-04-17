class DownPaymentServiceModel {
  final String id;
  final String invoiceNo;
  final String patientName;
  final String patientPhone;
  final String doctorId;
  final String serviceId;
  final double clinicPercent;
  final double servicePercent;
  double paidAmount;
  double? remainingAmount;
  final double totalAmount;
  final String createdAt;

  DownPaymentServiceModel({
    required this.id,
    required this.invoiceNo,
    required this.patientName,
    required this.patientPhone,
    required this.doctorId,
    required this.serviceId,
    required this.clinicPercent,
    required this.servicePercent,
    required this.totalAmount,
    this.paidAmount = 0,
    this.remainingAmount,
    required this.createdAt,
  });
  factory DownPaymentServiceModel.fromMap(Map<String, dynamic> map) =>
      DownPaymentServiceModel(
        id: map['id'],
        invoiceNo: map['invoice_no'],
        patientName: map['patient_name'],
        patientPhone: map['patient_phone'],
        doctorId: map['doctor_id'],
        serviceId: map['service_id'],
        clinicPercent: (map['clinic_percent'] as num).toDouble(),
        servicePercent: (map['service_percent'] as num).toDouble(),
        totalAmount: (map['total_amount'] as num).toDouble(),
        paidAmount: (map['paid_amount'] as num).toDouble(),
        remainingAmount: (map['remaining_amount'] as num).toDouble(),
        createdAt: map['created_at'],
      );

  Map<String, dynamic> toMap() => {
    'id': id,
    'invoice_no': invoiceNo,
    'patient_name': patientName,
    'patient_phone': patientPhone,
    'doctor_id': doctorId,
    'service_id': serviceId,
    'clinic_percent': clinicPercent,
    'service_percent': servicePercent,
    'total_amount': totalAmount,
    'paid_amount': paidAmount,
    'remaining_amount': remainingAmount,
    'created_at': createdAt,
  };
}
