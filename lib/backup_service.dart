import 'dart:io';
import 'package:path/path.dart';
import 'package:file_picker/file_picker.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class BackupService {
  static Future<String> getDbPath() async {
    final dbPath = await getDatabasesPath();
    return join(dbPath, "clinic_v3.db");
  }

  /// Create Backup
  static Future<String?> createBackup() async {
    final dbPath = await getDbPath();
    final dbFile = File(dbPath);

    String? selectedDir = await FilePicker.platform.getDirectoryPath();

    if (selectedDir == null) return null;

    final backupPath = join(
      selectedDir,
      "clinic_backup_${DateTime.now().millisecondsSinceEpoch}.db",
    );

    await dbFile.copy(backupPath);

    return backupPath;
  }

  /// Restore Backup
  static Future<void> restoreBackup() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['db'],
    );

    if (result == null) return;

    final backupFile = File(result.files.single.path!);
    final dbPath = await getDbPath();

    await backupFile.copy(dbPath);
  }
}
