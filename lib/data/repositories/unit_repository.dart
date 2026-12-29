import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/models/unit.dart';

class UnitRepository {
  Future<List<Unit>> findAll() async {
    final db = await DBProvider.instance.database;
    final maps = await db.query('units', orderBy: 'name ASC');
    return maps.map(Unit.fromMap).toList();
  }

  Future<int> insert(Unit unit) async {
    final db = await DBProvider.instance.database;
    return await db.insert('units', unit.toMap());
  }

  Future<int> update(Unit unit) async {
    final db = await DBProvider.instance.database;
    return await db.update(
      'units',
      unit.toMap(),
      where: 'id = ?',
      whereArgs: [unit.id],
    );
  }

  /// Throws a `DatabaseException` when a product or a purchase uses the unit.
  Future<int> delete(int id) async {
    final db = await DBProvider.instance.database;
    return await db.delete('units', where: 'id = ?', whereArgs: [id]);
  }
}
