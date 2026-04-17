import 'package:clinic_erp_system_v3/core/database/database_helper.dart';

class DeleteInvoicesRepo {
  DeleteInvoicesRepo._();
  static final DeleteInvoicesRepo instance = DeleteInvoicesRepo._();

  // ══════════════════════════════════════════════════════════════════════════
  // SERVICE INVOICES
  // ══════════════════════════════════════════════════════════════════════════

  /// Delete all service invoices
  Future<void> deleteAllServiceInvoices() async {
    final db = await DatabaseHelper.instance.database;
    await db.delete('serviceinvoices');
  }

  /// Delete service invoices between two dates
  Future<void> deleteServiceInvoicesBetweenDates(
    String startDate,
    String endDate,
  ) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete(
      'serviceinvoices',
      where: 'created_at BETWEEN ? AND ?',
      whereArgs: [startDate, endDate],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // DOCTOR INVOICES
  // ══════════════════════════════════════════════════════════════════════════

  /// Delete all doctor invoices
  Future<void> deleteAllDoctorInvoices() async {
    final db = await DatabaseHelper.instance.database;
    await db.delete('doctorinvoices');
  }

  /// Delete doctor invoices between two dates
  Future<void> deleteDoctorInvoicesBetweenDates(
    String startDate,
    String endDate,
  ) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete(
      'doctorinvoices',
      where: 'created_at BETWEEN ? AND ?',
      whereArgs: [startDate, endDate],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // DOWN PAYMENT INVOICES
  // ══════════════════════════════════════════════════════════════════════════

  /// Delete all down payment invoices (including their payment logs)
  Future<void> deleteAllDownPaymentInvoices() async {
    final db = await DatabaseHelper.instance.database;

    await db.transaction((txn) async {
      // Delete all payment logs first
      await txn.delete('down_payment_payments');

      // Then delete all invoices
      await txn.delete('down_payment_invoices');
    });
  }

  /// Delete down payment invoices between two dates (including their payment logs)
  Future<void> deleteDownPaymentInvoicesBetweenDates(
    String startDate,
    String endDate,
  ) async {
    final db = await DatabaseHelper.instance.database;

    await db.transaction((txn) async {
      // Get invoice IDs within the date range
      final invoices = await txn.query(
        'down_payment_invoices',
        columns: ['id'],
        where: 'created_at BETWEEN ? AND ?',
        whereArgs: [startDate, endDate],
      );

      if (invoices.isEmpty) return;

      final invoiceIds = invoices.map((i) => i['id'] as String).toList();

      // Delete payment logs for these invoices
      for (final id in invoiceIds) {
        await txn.delete(
          'down_payment_payments',
          where: 'invoice_id = ?',
          whereArgs: [id],
        );
      }

      // Delete the invoices themselves
      await txn.delete(
        'down_payment_invoices',
        where: 'created_at BETWEEN ? AND ?',
        whereArgs: [startDate, endDate],
      );
    });
  }

  // ══════════════════════════════════════════════════════════════════════════
  // DELETE ALL
  // ══════════════════════════════════════════════════════════════════════════

  /// Delete all invoices of all types
  Future<void> deleteAllInvoices() async {
    await Future.wait([
      deleteAllServiceInvoices(),
      deleteAllDoctorInvoices(),
      deleteAllDownPaymentInvoices(),
    ]);
  }

  /// Delete all invoices of all types between two dates
  Future<void> deleteAllInvoicesBetweenDates(
    String startDate,
    String endDate,
  ) async {
    await Future.wait([
      deleteServiceInvoicesBetweenDates(startDate, endDate),
      deleteDoctorInvoicesBetweenDates(startDate, endDate),
      deleteDownPaymentInvoicesBetweenDates(startDate, endDate),
    ]);
  }
}
