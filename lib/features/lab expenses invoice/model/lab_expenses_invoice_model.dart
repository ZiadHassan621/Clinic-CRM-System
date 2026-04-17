class LabExpensesInvoiceModel {
  final String id;
  final String invoiceNo;
  final String name;
  final String labName;
  String? note;
  final double clinicPercent;
  final double labPercent;
  final double price;
  final String createdAt;

  LabExpensesInvoiceModel({
    required this.id,
    required this.name,
    required this.labName,
    this.note,
    required this.invoiceNo,
    required this.clinicPercent,
    required this.labPercent,
    required this.price,
    required this.createdAt,
  });

  factory LabExpensesInvoiceModel.fromMap(Map<String, dynamic> map) {
    return LabExpensesInvoiceModel(
      id: map['id'],
      name: map['name'],
      labName: map['lab_name'],
      note: map['note'],
      invoiceNo: map['invoice_no'],
      clinicPercent: (map['clinic_percent'] as num).toDouble(),
      labPercent: (map['lab_percent'] as num).toDouble(),
      price: (map['price'] as num).toDouble(),
      createdAt: map['created_at'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'lab_name': labName,
      'note': note,
      'invoice_no': invoiceNo,
      'clinic_percent': clinicPercent,
      'lab_percent': labPercent,
      'price': price,
      'created_at': createdAt,
    };
  }
}
