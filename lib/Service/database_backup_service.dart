
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:billbuddy/DatabaseTable/database_table.dart';

class DatabaseBackupService {
  // Backup folder in Windows Documents
  Future<Directory> getBackupDirectory() async {
    final userProfile = Platform.environment['USERPROFILE'];

    if (userProfile == null) {
      throw Exception('Windows user folder not found.');
    }

    final documentsPath = p.join(
      userProfile,
      'Documents',
      'BillBuddy Backups',
    );

    final directory = Directory(documentsPath);

    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    return directory;
  }

  // Timestamp for backup filename
 String getTimestamp() {
  final now = DateTime.now();

  return '${now.year}_'
      '${now.month.toString().padLeft(2, '0')}'
      '${now.day.toString().padLeft(2, '0')}_'
      '${now.hour.toString().padLeft(2, '0')}'
      '${now.minute.toString().padLeft(2, '0')}'
      '${now.second.toString().padLeft(2, '0')}';
}

  // Create manual backup
  Future<File> createLocalBackup() async {
    final db = await DatabaseTable.instance.database;

    final originalDatabase = File(db.path);

    if (!await originalDatabase.exists()) {
      throw Exception('Original database not found.');
    }

    final backupDirectory = await getBackupDirectory();

    final backupFileName =
        'billbox_${getTimestamp()}.db';

    final backupPath = p.join(
      backupDirectory.path,
      backupFileName,
    );

    final escapedPath = backupPath.replaceAll("'", "''");

    // SQLite consistent backup
    await db.execute(
      "VACUUM INTO '$escapedPath'",
    );

    final backupFile = File(backupPath);

    if (!await backupFile.exists() ||
        await backupFile.length() == 0) {
      throw Exception('Backup creation failed.');
    }

    return backupFile;
  }

  // Get backup history
  Future<List<File>> getBackupFiles() async {
    final directory = await getBackupDirectory();

    final files = directory
        .listSync()
        .whereType<File>()
        .where((file) => file.path.toLowerCase().endsWith('.db'))
        .toList();

    files.sort(
      (a, b) => b.lastModifiedSync().compareTo(
        a.lastModifiedSync(),
      ),
    );

    return files;
  }
}
