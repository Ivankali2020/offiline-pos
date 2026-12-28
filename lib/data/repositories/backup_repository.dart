import 'dart:io';

import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/models/backup_file.dart';
import 'package:abpos/models/import_log.dart';
import 'package:path/path.dart';

class BackupRepository {
  /// The backups on this phone, newest first. They are read from the folder,
  /// because restoring one replaces the export log in the database.
  Future<List<BackupFile>> findBackups() async {
    final directory = await DBProvider.instance.backupDirectory();
    if (!await directory.exists()) return [];

    return [
      for (final file in directory.listSync().whereType<File>())
        if (extension(file.path) == '.db')
          BackupFile(
            path: file.path,
            name: basename(file.path),
            createdAt: file.lastModifiedSync(),
          ),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<List<ImportLog>> findRestores() async {
    final db = await DBProvider.instance.database;
    final maps = await db.query(
      'imports',
      where: "import_type = 'db_restore'",
      orderBy: 'COALESCE(completed_at, created_at) DESC, id DESC',
      limit: 20,
    );
    return maps.map(ImportLog.fromMap).toList();
  }
}
