import 'package:clinic_erp_system_v3/core/database/database_helper.dart';

Future<int> getNextInvoiceNumber(String type) async {
  final db = await DatabaseHelper.instance.database;

  final result = await db.query(
    'invoice_counters',
    where: 'name = ?',
    whereArgs: [type],
  );

  int value = result.first['value'] as int;
  String lastDate = result.first['last_date'] as String;

  String today = DateTime.now().toIso8601String().substring(0, 10);
  String storedDate = lastDate.substring(0, 10);

  if (today != storedDate) {
    value = 0; // reset daily
  }

  int next = value + 1;

  await db.update(
    'invoice_counters',
    {'value': next, 'last_date': DateTime.now().toIso8601String()},
    where: 'name = ?',
    whereArgs: [type],
  );

  return next;
}
