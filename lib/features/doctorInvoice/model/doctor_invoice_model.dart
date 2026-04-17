class DoctorInvoiceModel {
  final String id;
  final String invoiceNo;
  final String patientName;
  final String parientPhone;
  final String doctorId;
  final String clinicId;
  final double clinicPercent;
  final double doctorPercent;
  final String systemUser;
  final double amount;
  final String createdAt;

  DoctorInvoiceModel({
    required this.id,
    required this.invoiceNo,
    required this.patientName,
    required this.parientPhone,
    required this.doctorId,
    required this.clinicId,
    required this.clinicPercent,
    required this.doctorPercent,
    required this.systemUser,
    required this.amount,
    required this.createdAt,
  });

  factory DoctorInvoiceModel.fromMap(Map<String, dynamic> map) {
    return DoctorInvoiceModel(
      id: map['id'],
      invoiceNo: map['invoice_no'],
      patientName: map['patient_name'],
      parientPhone: map['patient_phone'],
      doctorId: map['doctor_id'],
      clinicId: map['clinic_id'],
      clinicPercent: map['clinic_percent'],
      doctorPercent: map['doctor_percent'],
      systemUser: map['system_user'],
      amount: (map['amount'] as num).toDouble(),
      createdAt: map['created_at'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'invoice_no': invoiceNo,
      'patient_name': patientName,
      'patient_phone': parientPhone,
      'doctor_id': doctorId,
      'clinic_id': clinicId,
      'clinic_percent': clinicPercent,
      'doctor_percent': doctorPercent,
      'system_user': systemUser,
      'amount': amount,
      'created_at': createdAt,
    };
  }
}
