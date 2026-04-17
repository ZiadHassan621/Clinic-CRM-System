import 'package:clinic_erp_system_v3/core/database/database_helper.dart';
import 'package:clinic_erp_system_v3/features/down%20payment%20service%20invoices/model/down_payment_service_model.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

// ── Payment Log Model ─────────────────────────────────────────────────────────
class DownPaymentLog {
  final String id;
  final String invoiceId;
  final String invoiceNo;
  final double clinicPercent;
  final double servicePercent;
  final double amount;
  final String paymentDate;

  const DownPaymentLog({
    required this.id,
    required this.invoiceId,
    required this.invoiceNo,
    required this.clinicPercent,
    required this.servicePercent,
    required this.amount,
    required this.paymentDate,
  });

  factory DownPaymentLog.fromMap(Map<String, dynamic> m) => DownPaymentLog(
    id: m['id'] as String,
    invoiceId: m['invoice_id'] as String,
    invoiceNo: m['invoice_no'],
    clinicPercent: (m['clinic_percent'] as num).toDouble(),
    servicePercent: (m['service_percent'] as num).toDouble(),
    amount: (m['amount'] as num).toDouble(),
    paymentDate: m['payment_date'] as String,
  );

  // ✅ FIX: Changed 'invoice' to 'invoice_no'
  Map<String, dynamic> toMap() => {
    'id': id,
    'invoice_id': invoiceId,
    'invoice_no': invoiceNo,
    'clinic_percent': clinicPercent,
    'service_percent': servicePercent,
    'amount': amount,
    'payment_date': paymentDate,
  };
}

// ── Repo ──────────────────────────────────────────────────────────────────────
class DownPaymentRepo {
  DownPaymentRepo._();
  static final DownPaymentRepo instance = DownPaymentRepo._();

  // ── Invoice ───────────────────────────────────────────────────────────────
  Future<void> addInvoice(DownPaymentServiceModel invoice) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert(
      'down_payment_invoices',
      invoice.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<DownPaymentServiceModel>> getInvoices() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query('down_payment_invoices');
    return result.map((i) => DownPaymentServiceModel.fromMap(i)).toList();
  }

  Future<void> updateInvoicePayment(String invoiceId, double amount) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'down_payment_invoices',
      where: 'id = ?',
      whereArgs: [invoiceId],
    );
    if (rows.isEmpty) return;

    final invoice = DownPaymentServiceModel.fromMap(rows.first);
    invoice.paidAmount += amount;
    invoice.remainingAmount = invoice.totalAmount - invoice.paidAmount;

    await db.update(
      'down_payment_invoices',
      invoice.toMap(),
      where: 'id = ?',
      whereArgs: [invoiceId],
    );
  }

  Future<void> deletePaymentInvoice(String invoiceId) async {
    final db = await DatabaseHelper.instance.database;

    await db.delete(
      'down_payment_payments',
      where: 'invoice_id = ?',
      whereArgs: [invoiceId],
    );
  }

  Future<void> deleteInvoice(String invoiceId) async {
    final db = await DatabaseHelper.instance.database;
    // Delete payment logs first (cascade manually)
    await db.delete(
      'down_payment_payments',
      where: 'invoice_id = ?',
      whereArgs: [invoiceId],
    );
    await db.delete(
      'down_payment_invoices',
      where: 'id = ?',
      whereArgs: [invoiceId],
    );
  }

  // ── Payment Log ───────────────────────────────────────────────────────────
  Future<void> addPaymentLog(DownPaymentLog downPaymentLog) async {
    final db = await DatabaseHelper.instance.database;

    await db.insert(
      'down_payment_payments',
      downPaymentLog.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<DownPaymentLog>> getPaymentLogs(String invoiceId) async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query(
      'down_payment_payments',
      where: 'invoice_id = ?',
      whereArgs: [invoiceId],
      orderBy: 'payment_date ASC',
    );
    return result.map((r) => DownPaymentLog.fromMap(r)).toList();
  }
}
