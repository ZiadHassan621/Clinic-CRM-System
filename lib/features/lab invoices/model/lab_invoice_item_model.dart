class LabInvoiceItemModel {
  final String id;
  final String invoiceId;
  final String testId;
  final String testName;
  final double price;
  final double clinicPercent;
  final double labPercent;

  LabInvoiceItemModel({
    required this.id,
    required this.invoiceId,
    required this.testId,
    required this.testName,
    required this.price,
    required this.clinicPercent,
    required this.labPercent,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'invoice_id': invoiceId,
      'test_id': testId,
      'test_name': testName,
      'price': price,
      'clinic_percent': clinicPercent,
      'lab_percent': labPercent,
    };
  }

  factory LabInvoiceItemModel.fromMap(Map<String, dynamic> map) {
    return LabInvoiceItemModel(
      id: map['id'],
      invoiceId: map['invoice_id'],
      testId: map['test_id'],
      testName: map['test_name'],
      price: (map['price'] as num).toDouble(),
      clinicPercent: (map['clinic_percent'] as num).toDouble(),
      labPercent: (map['lab_percent'] as num).toDouble(),
    );
  }
}
