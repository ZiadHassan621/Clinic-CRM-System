class SessionPackageModel {
  final String id;
  final String invoiceNo;
  final String clinicId;
  final String doctorId;
  final String? patientName;
  final String? patientPhone;
  final String sessionType;
  final int totalSessions;
  final int usedSessions;
  final int remainingSessions;
  final double totalAmount;
  final double doctorShare;
  final double clinicShare;
  final String createdAt;

  SessionPackageModel({
    required this.id,
    required this.invoiceNo,
    required this.clinicId,
    required this.doctorId,
    this.patientName,
    this.patientPhone,
    required this.sessionType,
    required this.totalSessions,
    required this.usedSessions,
    required this.remainingSessions,
    required this.totalAmount,
    required this.doctorShare,
    required this.clinicShare,
    required this.createdAt,
  });

  /// Convert object to Map (for insert/update)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'invoice_no': invoiceNo,
      'clinic_id': clinicId,
      'doctor_id': doctorId,
      'patient_name': patientName,
      'patient_phone': patientPhone,
      'session_type': sessionType,
      'total_sessions': totalSessions,
      'used_sessions': usedSessions,
      'remaining_sessions': remainingSessions,
      'total_amount': totalAmount,
      'doctor_share': doctorShare,
      'clinic_share': clinicShare,
      'created_at': createdAt,
    };
  }

  /// Create object from DB map
  factory SessionPackageModel.fromMap(Map<String, dynamic> map) {
    return SessionPackageModel(
      id: map['id'],
      invoiceNo: map['invoice_no'],
      clinicId: map['clinic_id'],
      doctorId: map['doctor_id'],
      patientName: map['patient_name'],
      patientPhone: map['patient_phone'],
      sessionType: map['session_type'],
      totalSessions: map['total_sessions'] ?? 0,
      usedSessions: map['used_sessions'] ?? 0,
      remainingSessions: map['remaining_sessions'] ?? 0,
      totalAmount: (map['total_amount'] as num).toDouble(),
      doctorShare: (map['doctor_share'] as num).toDouble(),
      clinicShare: (map['clinic_share'] as num).toDouble(),
      createdAt: map['created_at'],
    );
  }
}
