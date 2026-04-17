class LabExpensesAccountModel {
  final String invoiceNo;
  final String name;
  final String? note;
  final double clinicPercent;
  final double labPercent;
  final double clinicShare;
  final double labShare;
  final double price;
  final String createdAt;

  LabExpensesAccountModel({
    required this.invoiceNo,
    required this.name,
    this.note,
    required this.clinicPercent,
    required this.labPercent,
    required this.clinicShare,
    required this.labShare,
    required this.price,
    required this.createdAt,
  });

  factory LabExpensesAccountModel.fromMap(Map<String, dynamic> map) {
    return LabExpensesAccountModel(
      invoiceNo: map['invoice_no'],
      name: map['name'],
      note: map['note'],
      clinicPercent: (map['clinic_percent'] as num).toDouble(),
      labPercent: (map['lab_percent'] as num).toDouble(),
      clinicShare: (map['clinic_share'] as num).toDouble(),
      labShare: (map['lab_share'] as num).toDouble(),
      price: (map['price'] as num).toDouble(),
      createdAt: map['created_at'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'invoice_no': invoiceNo,
      'name': name,
      'note': note,
      'clinic_percent': clinicPercent,
      'lab_percent': labPercent,
      'clinic_share': clinicShare,
      'lab_share': labShare,
      'price': price,
      'created_at': createdAt,
    };
  }
}
