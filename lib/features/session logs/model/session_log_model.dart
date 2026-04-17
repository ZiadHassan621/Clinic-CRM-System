class SessionLogModel {
  final String id;
  final String packageId;
  final String sessionDate;
  final String notes;

  SessionLogModel({
    required this.id,
    required this.packageId,
    required this.sessionDate,
    required this.notes,
  });

  factory SessionLogModel.fromMap(Map<String, dynamic> map) {
    return SessionLogModel(
      id: map['id'],
      packageId: map['package_id'],
      sessionDate: map['session_date'],
      notes: map['notes'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'package_id': packageId,
      'session_date': sessionDate,
      'notes': notes,
    };
  }
}
