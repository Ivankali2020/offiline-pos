import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/data/repositories/cash_register_repository.dart';
import 'package:abpos/models/expense.dart';
import 'package:abpos/models/register_movement.dart';
import 'package:sqflite/sqflite.dart';

class ExpenseRepository {
  Future<List<Expense>> findAll() async {
    final db = await DBProvider.instance.database;
    final maps = await db.rawQuery('''
      SELECT
        expanses.*,
        expanse_categories.name AS category_name,
        expanse_categories.icon AS category_icon
      FROM expanses
      INNER JOIN expanse_categories
        ON expanse_categories.id = expanses.expanse_category_id
      ORDER BY COALESCE(expanses.created_at, '') DESC, expanses.id DESC
    ''');
    return maps.map((map) => Expense.fromMap(map)).toList();
  }

  Future<int> insert(Expense expense) async {
    final db = await DBProvider.instance.database;
    return db.transaction((txn) async {
      final id = await txn.insert('expanses', expense.toMap());
      await _record(txn, id, expense);
      return id;
    });
  }

  Future<int> update(Expense expense) async {
    final db = await DBProvider.instance.database;
    return db.transaction((txn) async {
      final id = expense.id!;
      final rows = await txn.query(
        'expanses',
        columns: ['created_at'],
        where: 'id = ?',
        whereArgs: [id],
      );
      final oldDate = rows.firstOrNull?['created_at'] as String?;
      final changed = await txn.update(
        'expanses',
        expense.toMap(),
        where: 'id = ?',
        whereArgs: [id],
      );

      // One that was saved while the register was closed stays out of it. One
      // that was only left out for its old date is counted with a newer date.
      final wasCounted = await CashRegisterRepository.remove(
        txn,
        expenseId: id,
      );
      final register = await CashRegisterRepository.findOpenIn(txn);
      if (wasCounted ||
          (register != null &&
              CashRegisterRepository.isBefore(oldDate, register))) {
        await _record(txn, id, expense);
      }
      return changed;
    });
  }

  Future<int> delete(int id) async {
    final db = await DBProvider.instance.database;
    return db.transaction((txn) async {
      await CashRegisterRepository.remove(txn, expenseId: id);
      return txn.delete('expanses', where: 'id = ?', whereArgs: [id]);
    });
  }

  /// An expense only stores the name of its payment method.
  static Future<void> _record(Transaction txn, int id, Expense expense) async {
    final payments = await txn.query(
      'payments',
      columns: ['id'],
      where: 'LOWER(TRIM(name)) = LOWER(TRIM(?))',
      whereArgs: [expense.paymentMethod],
      orderBy: 'is_cash DESC, id',
      limit: 1,
    );
    await CashRegisterRepository.record(
      txn,
      RegisterMovementType.expense,
      amount: -expense.amount,
      paymentId: payments.firstOrNull?['id'] as int?,
      date: expense.createdAt,
      expenseId: id,
    );
  }
}
