// class Payment {
//   final String id;
//   final String invoiceId;
//   final String invoiceNo;
//   final double amount;
//   final DateTime paymentDate;

//   Payment({
//     required this.id,
//     required this.invoiceId,
//     required this.invoiceNo,
//     required this.amount,
//     DateTime? paymentDate,
//   }) : paymentDate = paymentDate ?? DateTime.now();

//   factory Payment.fromMap(Map<String, dynamic> map) => Payment(
//     id: map['id'],
//     invoiceId: map['invoice_id'],
//     invoiceNo: map['invoice_no'],
//     amount: map['amount'],
//     paymentDate: DateTime.parse(map['payment_date']),
//   );

//   Map<String, dynamic> toMap() => {
//     'id': id,
//     'invoice_id': invoiceId,
//     'invoice_no': invoiceNo,
//     'amount': amount,
//     'payment_date': paymentDate.toIso8601String(),
//   };
// }
