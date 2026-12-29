/// A backup of the database that is stored on this phone.
class BackupFile {
  const BackupFile({
    required this.path,
    required this.name,
    required this.createdAt,
  });

  final String path;
  final String name;
  final DateTime createdAt;
}
