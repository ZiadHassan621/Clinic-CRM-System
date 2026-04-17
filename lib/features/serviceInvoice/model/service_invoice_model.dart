class ServiceInvoiceModel {
  final String id;
  final String invoiceNo;
  final String systemUser;
  final double servicePrice;
  final double amountPaid;
  final double servicePercent;
  final double clinicPercent;
  final String serviceId;
  String? doctorId;
  String? nurseId;
  String? patientPhone;
  String? patientName;
  final String createdAt;

  ServiceInvoiceModel({
    required this.id,
    required this.invoiceNo,
    required this.systemUser,
    required this.servicePrice,
    required this.servicePercent,
    required this.clinicPercent,
    required this.amountPaid,
    required this.serviceId,
    this.doctorId,
    this.nurseId,
    this.patientPhone,
    this.patientName,
    required this.createdAt,
  });

  factory ServiceInvoiceModel.fromMap(Map<String, dynamic> map) {
    return ServiceInvoiceModel(
      id: map['id'],
      invoiceNo: map['invoice_no'],
      systemUser: map['system_user'],
      servicePrice: (map['amount'] as num).toDouble(),
      servicePercent: (map['service_percent'] as num).toDouble(),
      clinicPercent: (map['clinic_percent'] as num).toDouble(),
      amountPaid: (map['amount_paid'] as num).toDouble(),
      serviceId: map['service_id'],
      doctorId: map['doctor_id'],
      nurseId: map['nurse_id'],
      patientPhone: map['patient_phone'],
      patientName: map['patient_name'],
      createdAt: map['created_at'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'invoice_no': invoiceNo,
      'system_user': systemUser,
      'amount': servicePrice,
      'service_percent': servicePercent,
      'clinic_percent': clinicPercent,
      'amount_paid': amountPaid,
      'service_id': serviceId,
      'doctor_id': doctorId,
      'nurse_id': nurseId,
      'patient_phone': patientPhone,
      'patient_name': patientName,
      'created_at': createdAt,
    };
  }
}
