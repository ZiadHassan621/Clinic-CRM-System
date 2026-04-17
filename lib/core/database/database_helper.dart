import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:uuid/uuid.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('clinic_v3.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        password TEXT NOT NULL,
        role TEXT NOT NULL DEFAULT 'ADMIN'
      )
    ''');
    await db.insert('users', {
      'id': const Uuid().v4(),
      'name': 'admin',
      'password': '1234',
      'role': 'ADMIN',
    });
    await db.execute('''
      CREATE TABLE clinics (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      is_active INTEGER
      )
    ''');
    await db.execute('''
   CREATE TABLE doctors (
   id TEXT PRIMARY KEY,
   clinic_id TEXT NOT NULL,
   name TEXT NOT NULL,
   price REAL NOT NULL,
   clinic_percent REAL NOT NULL,
   doctor_percent REAL NOT NULL,
   is_active INTEGER,
   FOREIGN KEY (clinic_id) REFERENCES clinics (id) 
     ON DELETE CASCADE
     ON UPDATE CASCADE
   )
''');
    await db.execute('''
     CREATE TABLE invoice_counters(
  name TEXT PRIMARY KEY,
  value INTEGER,
 last_date TEXT
)
    ''');
    await db.insert('invoice_counters', {
      'name': 'doctor',
      'value': 0,
      'last_date': DateTime.now().toIso8601String(),
    });
    await db.insert('invoice_counters', {
      'name': 'down_payment',
      'value': 0,
      'last_date': DateTime.now().toIso8601String(),
    });
    await db.insert('invoice_counters', {
      'name': 'service',
      'value': 0,
      'last_date': DateTime.now().toIso8601String(),
    });
    await db.insert('invoice_counters', {
      'name': 'lab',
      'value': 0,
      'last_date': DateTime.now().toIso8601String(),
    });
    await db.insert('invoice_counters', {
      'name': 'medical',
      'value': 0,
      'last_date': DateTime.now().toIso8601String(),
    });
    await db.insert('invoice_counters', {
      'name': 'session_package',
      'value': 0,
      'last_date': DateTime.now().toIso8601String(),
    });
    await db.insert('invoice_counters', {
      'name': 'lab_expenses',
      'value': 0,
      'last_date': DateTime.now().toIso8601String(),
    });

    await db.execute('''
CREATE TABLE doctorinvoices(
  id TEXT PRIMARY KEY,
  invoice_no TEXT NOT NULL,
  patient_name TEXT NOT NULL,
  patient_phone TEXT,
  doctor_id TEXT NOT NULL,
  clinic_id TEXT NOT NULL,
  clinic_percent REAL NOT NULL,
  doctor_percent REAL NOT NULL,
  system_user TEXT NOT NULL,
  amount REAL NOT NULL,
  created_at TEXT NOT NULL,
  
  FOREIGN KEY (doctor_id) REFERENCES doctors (id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
    
  FOREIGN KEY (clinic_id) REFERENCES clinics (id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
)
''');
    await db.execute('''
CREATE TABLE nurses(
id TEXT PRIMARY KEY,
name TEXT NOT NULL,
is_active INTEGER
)
''');
    // ✅ UPDATED SERVICES TABLE
    await db.execute('''
CREATE TABLE services(
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  price REAL NOT NULL,
  clinic_percent REAL NOT NULL,
  service_percent REAL NOT NULL,
  allow_down_payment INTEGER NOT NULL DEFAULT 0,
  is_active INTEGER
)
''');

    await db.execute('''
CREATE TABLE down_payment_invoices(
  id TEXT PRIMARY KEY,
  invoice_no TEXT NOT NULL,
  patient_name TEXT NOT NULL,
  patient_phone TEXT NOT NULL,
  doctor_id TEXT NOT NULL,
  service_id TEXT NOT NULL,
  clinic_percent REAL NOT NULL,
  service_percent REAL NOT NULL,
  total_amount REAL NOT NULL,
  paid_amount REAL NOT NULL DEFAULT 0,
  remaining_amount REAL NOT NULL,
  created_at TEXT,
  FOREIGN KEY(service_id) REFERENCES services(id),
  FOREIGN KEY(doctor_id) REFERENCES doctors(id)
)

''');

    await db.execute('''
CREATE TABLE down_payment_payments (
  id TEXT PRIMARY KEY,
  invoice_id TEXT NOT NULL,
  invoice_no TEXT NOT NULL,
  amount REAL NOT NULL,
  service_percent REAL NOT NULL,
  clinic_percent REAL NOT NULL,
  payment_date TEXT NOT NULL,
  FOREIGN KEY(invoice_id) REFERENCES down_payment_invoices(id)
)''');

    await db.execute('''
CREATE TABLE payments(
  id TEXT PRIMARY KEY,
  invoice_id TEXT NOT NULL,
  amount REAL NOT NULL,
  payment_date TEXT,
  FOREIGN KEY(invoice_id) REFERENCES invoices(id)
)
''');

    await db.execute('''
CREATE TABLE serviceinvoices(
  id TEXT PRIMARY KEY,
  invoice_no TEXT NOT NULL,
  service_id TEXT NOT NULL,
  doctor_id TEXT,
  nurse_id TEXT,
  patient_name TEXT,
  patient_phone TEXT,
  clinic_percent REAL NOT NULL,
  service_percent REAL NOT NULL,
  amount_paid REAL,
  applied_down_payment REAL DEFAULT 0,
  system_user TEXT NOT NULL,
  amount REAL NOT NULL,
  created_at TEXT NOT NULL,
  FOREIGN KEY (doctor_id) REFERENCES doctors (id),
  FOREIGN KEY (nurse_id) REFERENCES nurses (id),
  FOREIGN KEY (service_id) REFERENCES services (id)
)
''');
    await db.execute('''
CREATE TABLE labtests(
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  lab_percent REAL NOT NULL,
  clinic_percent REAL NOT NULL,
  price REAL NOT NULL,
  is_active INTEGER
)
''');

    await db.execute('''
    CREATE TABLE labinvoices(
      id TEXT PRIMARY KEY,
      invoice_no TEXT NOT NULL,
      patient_name TEXT NOT NULL,
      patient_phone TEXT,
      system_user TEXT NOT NULL,
      amount REAL NOT NULL,
      created_at TEXT NOT NULL
    )
    ''');
    await db.execute('''CREATE TABLE labinvoice_items(
  id TEXT PRIMARY KEY,
  invoice_id TEXT NOT NULL,
  test_id TEXT NOT NULL,
  test_name TEXT NOT NULL,
  price REAL NOT NULL,
  clinic_percent REAL NOT NULL,
  lab_percent REAL NOT NULL,
  FOREIGN KEY (invoice_id) REFERENCES labinvoices(id)
)''');
    await db.execute('''
CREATE TABLE labexpensesinvoices(
id TEXT PRIMARY KEY,
invoice_no TEXT NOT NULL,
name TEXT NOT NULL,
lab_name TEXT NOT NULL,
note TEXT,
clinic_percent REAL NOT NULL,
lab_percent REAL NOT NULL,
price REAL NOT NULL,
created_at TEXT NOT NULL
)
''');

    await db.execute('''
CREATE TABLE medicalexaminations(
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  medical_examination_percent REAL NOT NULL,
  clinic_percent REAL NOT NULL,
  price REAL NOT NULL,
  is_active INTEGER
)
''');

    await db.execute('''
    CREATE TABLE medicalexaminationinvoices(
      id TEXT PRIMARY KEY,
      invoice_no TEXT NOT NULL,
      patient_name TEXT NOT NULL,
      patient_phone TEXT,
      system_user TEXT NOT NULL,
      amount REAL NOT NULL,
      created_at TEXT NOT NULL
    )
    ''');
    await db.execute('''CREATE TABLE medicalexaminationinvoice_items(
  id TEXT PRIMARY KEY,
  invoice_id TEXT NOT NULL,
  test_id TEXT NOT NULL,
  test_name TEXT NOT NULL,
  price REAL NOT NULL,
  clinic_percent REAL NOT NULL,
  medical_examination_percent REAL NOT NULL,
  FOREIGN KEY (invoice_id) REFERENCES medicalexaminationinvoices(id)
)''');
    await db.execute('''
CREATE TABLE session_types (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  is_active INTEGER NOT NULL
)
''');

    await db.execute('''
CREATE TABLE session_packages(
  id TEXT PRIMARY KEY,
  invoice_no TEXT NOT NULL,
  clinic_id TEXT NOT NULL,
  patient_name TEXT,
  patient_phone TEXT,
  doctor_id TEXT NOT NULL,
  session_type TEXT NOT NULL,
  total_sessions INTEGER,
  used_sessions INTEGER,
  remaining_sessions INTEGER,
  total_amount REAL NOT NULL,
  doctor_share REAL NOT NULL,
  clinic_share REAL NOT NULL,
  created_at TEXT NOT NULL,
  FOREIGN KEY (doctor_id) REFERENCES doctors (id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  FOREIGN KEY (clinic_id) REFERENCES clinics(id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
)
''');
    await db.execute('''
CREATE TABLE session_logs (
  id TEXT PRIMARY KEY,
  package_id TEXT,
  patient_id TEXT,
  doctor_id TEXT,
  session_date TEXT,
  notes TEXT
)
''');
  }

  // ✅ Close DB
  Future close() async {
    final db = await instance.database;
    db.close();
  }
}
