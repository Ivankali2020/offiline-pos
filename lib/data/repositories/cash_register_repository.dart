import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/data/repositories/order_filter.dart' show dayOf;
import 'package:abpos/models/cash_register.dart';
import 'package:abpos/models/register_movement.dart';
import 'package:abpos/utils/date_range.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:sqflite/sqflite.dart';

/// Thrown when the feature is turned off while a register is open.
class RegisterOpenException implements Exception {
  const RegisterOpenException();
}

/// The cash register: one opening after the other, and the money that moved in
/// each.
///
/// Sales, refunds, expenses and supplier payments call [record] in their own
/// transaction. It only counts them while a register is open. What moves while it
/// is closed is already part of the next opening count.
class CashRegisterRepository {
  static const _openRegister = 'closed_at IS NULL';

  // ---------------------------------------------------------------------------
  // Changes in the transaction of another repository
  // ---------------------------------------------------------------------------

  /// Adds money that came in, or that went out when [amount] is below 0, to the
  /// open register. [date] is the date of the record: when it is before the day
  /// of the opening, the money was in an earlier count.
  static Future<void> record(
    Transaction txn,
    RegisterMovementType type, {
    required double amount,
    required int? paymentId,
    String? date,
    String? note,
    int? orderId,
    int? orderReturnId,
    int? expenseId,
    int? purchaseId,
    int? purchasePaymentId,
  }) async {
    if (amount == 0) return;
    final register = await _findOpenIn(txn);
    if (register == null || isBefore(date, register)) return;

    await txn.insert('register_movements', {
      'register_id': register.id,
      'type': type.value,
      'payment_id': paymentId,
      'amount': amount,
      'note': note,
      'order_id': orderId,
      'order_return_id': orderReturnId,
      'expanse_id': expenseId,
      'purchase_id': purchaseId,
      'purchase_payment_id': purchasePaymentId,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  /// Takes the money of a deleted or changed record out of the open register.
  /// Returns whether it was there. A closed register never changes.
  static Future<bool> remove(
    Transaction txn, {
    int? orderReturnId,
    int? expenseId,
    int? purchasePaymentId,
  }) async {
    final (column, id) = switch ((orderReturnId, expenseId)) {
      (final id?, _) => ('order_return_id', id),
      (_, final id?) => ('expanse_id', id),
      _ => ('purchase_payment_id', purchasePaymentId!),
    };
    final deleted = await txn.rawDelete(
      '''
      DELETE FROM register_movements
      WHERE $column = ? AND register_id IN (
        SELECT id FROM cash_registers WHERE $_openRegister
      )
      ''',
      [id],
    );
    return deleted > 0;
  }

  /// Whether [date] is before the day on which the register was opened.
  static bool isBefore(String? date, CashRegister register) =>
      date != null && dayOf(date).compareTo(dayOf(register.openedAt)) < 0;

  static Future<CashRegister?> _findOpenIn(DatabaseExecutor db) async {
    final rows = await db.query('cash_registers', where: _openRegister);
    return rows.isEmpty ? null : CashRegister.fromMap(rows.single);
  }

  static Future<CashRegister?> findOpenIn(Transaction txn) => _findOpenIn(txn);

  // ---------------------------------------------------------------------------
  // The pages
  // ---------------------------------------------------------------------------

  Future<void> setEnabled(bool isOn) async {
    final db = await DBProvider.instance.database;
    await db.transaction((txn) async {
      if (!isOn && await _findOpenIn(txn) != null) {
        throw const RegisterOpenException();
      }
      await txn.update('settings', {
        'cash_register_enabled': isOn ? 1 : 0,
        'updated_at': DateTime.now().toIso8601String(),
      });
    });
  }

  Future<CashRegister?> findOpen() async =>
      _findOpenIn(await DBProvider.instance.database);

  /// What stayed in the drawer the last time, or null before the first closing.
  Future<double?> findKeptAmount() async {
    final db = await DBProvider.instance.database;
    final rows = await db.query(
      'cash_registers',
      columns: ['kept_amount'],
      where: 'closed_at IS NOT NULL',
      orderBy: 'id DESC',
      limit: 1,
    );
    return (rows.firstOrNull?['kept_amount'] as num?)?.toDouble();
  }

  /// Fails when a register is already open.
  Future<void> open({
    required double amount,
    String? name,
    DateTime? now,
  }) async {
    final db = await DBProvider.instance.database;
    await db.insert('cash_registers', {
      'opened_at': (now ?? DateTime.now()).toIso8601String(),
      'opening_amount': amount,
      'opened_by': name,
    });
  }

  /// Small change, money for the bank and so on. [amount] is below 0 for what
  /// goes out.
  Future<void> addCashMove({required double amount, String? note}) async {
    final db = await DBProvider.instance.database;
    await db.transaction((txn) async {
      final cash = await txn.query('payments', where: 'is_cash = 1');
      await record(
        txn,
        amount > 0 ? RegisterMovementType.cashIn : RegisterMovementType.cashOut,
        amount: amount,
        paymentId: cash.single['id'] as int,
        note: note,
      );
    });
  }

  /// The totals by reason and payment method.
  Future<List<RegisterTotal>> findTotals(int registerId) async =>
      _findTotalsIn(await DBProvider.instance.database, registerId);

  static Future<List<RegisterTotal>> _findTotalsIn(
    DatabaseExecutor db,
    int registerId,
  ) async {
    final rows = await db.rawQuery(
      '''
      SELECT m.type, m.payment_id, IFNULL(p.is_cash, 0) AS is_cash,
        SUM(m.amount) AS amount
      FROM register_movements m
      LEFT JOIN payments p ON p.id = m.payment_id
      WHERE m.register_id = ?
      GROUP BY m.type, m.payment_id
      ORDER BY MIN(m.id)
      ''',
      [registerId],
    );
    return [
      for (final row in rows)
        (
          type: RegisterMovementType.of(row['type'] as String),
          paymentId: row['payment_id'] as int?,
          isCash: row['is_cash'] == 1,
          amount: (row['amount'] as num).toDouble(),
        ),
    ];
  }

  /// What should be in the drawer: the opening cash and all cash since then.
  static double expectedCash(
    CashRegister register,
    Iterable<RegisterTotal> totals,
  ) => totals
      .where((total) => total.isCash)
      .fold(register.openingAmount, (sum, total) => sum + total.amount);

  /// Newest first.
  Future<List<RegisterMovement>> findMovements(int registerId) async {
    final db = await DBProvider.instance.database;
    final rows = await db.rawQuery(
      '''
      SELECT m.*, IFNULL(p.is_cash, 0) AS is_cash,
        e.description AS expense_note,
        IFNULL(o.invoice_number, pu.invoice_number) AS invoice_number
      FROM register_movements m
      LEFT JOIN payments p ON p.id = m.payment_id
      LEFT JOIN orders o ON o.id = m.order_id
      LEFT JOIN purchases pu ON pu.id = m.purchase_id
      LEFT JOIN expanses e ON e.id = m.expanse_id
      WHERE m.register_id = ?
      ORDER BY m.id DESC
      ''',
      [registerId],
    );
    return rows.map(RegisterMovement.fromMap).toList();
  }

  /// Closes the open register. What should be there is worked out again here, so
  /// that it matches the movements.
  Future<CashRegister> close(
    CashRegister register, {
    required double counted,
    required double kept,
    String? name,
    String? note,
    DateTime? now,
  }) async {
    final db = await DBProvider.instance.database;
    return db.transaction((txn) async {
      final totals = await _findTotalsIn(txn, register.id);
      final changed = await txn.update(
        'cash_registers',
        {
          'closed_at': (now ?? DateTime.now()).toIso8601String(),
          'expected_amount': expectedCash(register, totals),
          'counted_amount': counted,
          'kept_amount': kept,
          'closed_by': name,
          'note': note,
        },
        where: 'id = ? AND $_openRegister',
        whereArgs: [register.id],
      );
      if (changed == 0) throw StateError('The register is not open');
      final rows = await txn.query(
        'cash_registers',
        where: 'id = ?',
        whereArgs: [register.id],
      );
      return CashRegister.fromMap(rows.single);
    });
  }

  /// The closed registers that were opened in [range], newest first.
  Future<List<CashRegister>> findClosed(DateRange range) async {
    final start = range.start, end = range.end;
    final db = await DBProvider.instance.database;
    final rows = await db.query(
      'cash_registers',
      where: [
        'closed_at IS NOT NULL',
        if (start != null) 'substr(opened_at, 1, 10) >= ?',
        if (end != null) 'substr(opened_at, 1, 10) <= ?',
      ].join(' AND '),
      whereArgs: [
        if (start != null) formatDateInput(start),
        if (end != null) formatDateInput(end),
      ],
      orderBy: 'id DESC',
    );
    return rows.map(CashRegister.fromMap).toList();
  }
}
