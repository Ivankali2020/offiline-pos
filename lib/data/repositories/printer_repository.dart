import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/models/printer.dart';
import 'package:sqflite/sqflite.dart';

/// The receipt printers. As long as there are any, exactly one is the default.
class PrinterRepository {
  Future<List<Printer>> findAll() async {
    final db = await DBProvider.instance.database;
    final maps = await db.query(
      'printers',
      orderBy: 'is_default DESC, name ASC',
    );
    return maps.map(Printer.fromMap).toList();
  }

  Future<void> insert(Printer printer) {
    return _change((txn) async {
      final id = await txn.insert('printers', printer.toMap());
      if (printer.isDefault) await _makeDefault(txn, id);
    });
  }

  Future<void> update(Printer printer) {
    return _change((txn) async {
      await txn.update(
        'printers',
        printer.toMap(),
        where: 'id = ?',
        whereArgs: [printer.id],
      );
      if (printer.isDefault) await _makeDefault(txn, printer.id!);
    });
  }

  Future<void> delete(int id) {
    return _change(
      (txn) => txn.delete('printers', where: 'id = ?', whereArgs: [id]),
    );
  }

  Future<void> setDefault(int id) => _change((txn) => _makeDefault(txn, id));

  /// Runs [change] and then makes the first printer the default if none is.
  Future<void> _change(Future<void> Function(Transaction txn) change) async {
    final db = await DBProvider.instance.database;
    await db.transaction((txn) async {
      await change(txn);
      await txn.rawUpdate('''
        UPDATE printers SET is_default = 1
        WHERE id = (SELECT id FROM printers ORDER BY name, id LIMIT 1)
          AND NOT EXISTS (SELECT 1 FROM printers WHERE is_default = 1)
      ''');
    });
  }

  Future<void> _makeDefault(Transaction txn, int id) =>
      txn.rawUpdate('UPDATE printers SET is_default = (id = ?)', [id]);
}
