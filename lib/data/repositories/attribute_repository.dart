import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/models/attribute.dart';
import 'package:abpos/models/attribute_value.dart';

class AttributeRepository {
  Future<List<Attribute>> findAll() async {
    final db = await DBProvider.instance.database;
    final maps = await db.query('attributes', orderBy: 'name ASC');
    return maps.map((map) => Attribute.fromMap(map)).toList();
  }

  /// The values of every attribute, by the id of the attribute.
  Future<Map<int, List<AttributeValue>>> findValues() async {
    final db = await DBProvider.instance.database;
    final maps = await db.query('attribute_values', orderBy: 'value ASC');
    final values = <int, List<AttributeValue>>{};
    for (final value in maps.map(AttributeValue.fromMap)) {
      (values[value.attributeId] ??= []).add(value);
    }
    return values;
  }

  Future<List<AttributeValue>> findValuesByAttributeId(int attributeId) async {
    final db = await DBProvider.instance.database;
    final maps = await db.query(
      'attribute_values',
      where: 'attribute_id = ?',
      whereArgs: [attributeId],
      orderBy: 'value ASC',
    );
    return maps.map((map) => AttributeValue.fromMap(map)).toList();
  }

  Future<bool> isAttributeUsed(int id) =>
      _isUsed(id, column: 'attribute_id', variantKey: 'attribute_id');

  Future<bool> isValueUsed(int id) =>
      _isUsed(id, column: 'attribute_value_id', variantKey: 'value_id');

  /// Products point to an attribute with [column]. Variants keep theirs as
  /// JSON text, where the id follows [variantKey].
  Future<bool> _isUsed(
    int id, {
    required String column,
    required String variantKey,
  }) async {
    final db = await DBProvider.instance.database;
    final rows = await db.rawQuery(
      '''
      SELECT 1 FROM product_attribute_values WHERE $column = ?
      UNION ALL
      SELECT 1 FROM variants WHERE attributes LIKE ?
      LIMIT 1
      ''',
      [id, '%"$variantKey":$id,%'],
    );
    return rows.isNotEmpty;
  }

  /// Saves [attribute] with all its [values], or nothing if one step fails.
  Future<void> save(
    Attribute attribute, {
    required List<AttributeValue> values,
    required List<int> removedValueIds,
  }) async {
    final db = await DBProvider.instance.database;
    await db.transaction((txn) async {
      var id = attribute.id;
      if (id == null) {
        id = await txn.insert('attributes', attribute.toMap());
      } else {
        await txn.update(
          'attributes',
          attribute.toMap(),
          where: 'id = ?',
          whereArgs: [id],
        );
      }

      for (final valueId in removedValueIds) {
        await txn.delete(
          'attribute_values',
          where: 'id = ?',
          whereArgs: [valueId],
        );
      }

      for (final value in values) {
        final map = {...value.toMap(), 'attribute_id': id};
        if (value.id == null) {
          await txn.insert('attribute_values', map);
        } else {
          await txn.update(
            'attribute_values',
            map,
            where: 'id = ?',
            whereArgs: [value.id],
          );
        }
      }
    });
  }

  Future<int> delete(int id) async {
    final db = await DBProvider.instance.database;
    return await db.transaction((txn) async {
      await txn.delete(
        'attribute_values',
        where: 'attribute_id = ?',
        whereArgs: [id],
      );
      return await txn.delete('attributes', where: 'id = ?', whereArgs: [id]);
    });
  }
}
