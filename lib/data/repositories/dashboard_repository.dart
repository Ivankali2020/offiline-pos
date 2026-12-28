import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/data/repositories/paid_shares.dart';
import 'package:sqflite/sqflite.dart';

class DashboardTotals {
  const DashboardTotals({
    this.sales = 0,
    this.profit = 0,
    this.orders = 0,
    this.expenses = 0,
  });

  final double sales;
  final double profit;
  final double orders;
  final double expenses;

  DashboardTotals operator +(DashboardTotals other) => DashboardTotals(
    sales: sales + other.sales,
    profit: profit + other.profit,
    orders: orders + other.orders,
    expenses: expenses + other.expenses,
  );
}

class BestSeller {
  const BestSeller({
    required this.productId,
    required this.name,
    required this.quantity,
    required this.sales,
  });

  final int productId;
  final String name;
  final int quantity;
  final double sales;
}

class DashboardRepository {
  Future<int> countOrders() async {
    final db = await DBProvider.instance.database;
    final result = await db.rawQuery('SELECT COUNT(*) AS count FROM orders');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<double> totalSales() async {
    final db = await DBProvider.instance.database;
    final result = await db.rawQuery(
      'SELECT IFNULL(SUM(total_price), 0) AS total FROM orders',
    );
    if (result.isEmpty || result.first['total'] == null) {
      return 0.0;
    }
    return double.tryParse(result.first['total'].toString()) ?? 0.0;
  }

  Future<double> totalProfit() async {
    final db = await DBProvider.instance.database;
    final result = await db.rawQuery('''
      SELECT IFNULL(SUM($netProfit), 0) AS total
      FROM order_products op
      JOIN $paidShares s ON s.order_id = op.order_id
      ''');
    if (result.isEmpty || result.first['total'] == null) {
      return 0.0;
    }
    return double.tryParse(result.first['total'].toString()) ?? 0.0;
  }

  Future<double> totalExpenses() async {
    final db = await DBProvider.instance.database;
    final result = await db.rawQuery(
      "SELECT IFNULL(SUM(amount), 0) AS total FROM expanses WHERE transaction_type = 'expense'",
    );
    if (result.isEmpty || result.first['total'] == null) {
      return 0.0;
    }
    return double.tryParse(result.first['total'].toString()) ?? 0.0;
  }

  Future<double> totalCapital() async {
    final db = await DBProvider.instance.database;
    final result = await db.rawQuery(
      "SELECT IFNULL(SUM(amount), 0) AS total FROM expanses WHERE transaction_type = 'capital'",
    );
    if (result.isEmpty || result.first['total'] == null) {
      return 0.0;
    }
    return double.tryParse(result.first['total'].toString()) ?? 0.0;
  }

  Future<double> totalAllExpenses() async {
    final db = await DBProvider.instance.database;
    final result = await db.rawQuery(
      "SELECT IFNULL(SUM(amount), 0) AS total FROM expanses",
    );
    if (result.isEmpty || result.first['total'] == null) {
      return 0.0;
    }
    return double.tryParse(result.first['total'].toString()) ?? 0.0;
  }

  Future<double> totalReturnAmount() async {
    final db = await DBProvider.instance.database;
    final result = await db.rawQuery(
      'SELECT IFNULL(SUM(total_refund_amount), 0) AS total FROM order_return_products WHERE is_restocked = 0',
    );
    if (result.isEmpty || result.first['total'] == null) {
      return 0.0;
    }
    return double.tryParse(result.first['total'].toString()) ?? 0.0;
  }

  Future<int> itemsInStock() async {
    final db = await DBProvider.instance.database;
    final result = await db.rawQuery('''
      SELECT
        (SELECT IFNULL(SUM(stock_quantity), 0)
         FROM products WHERE has_variant = 0)
        +
        (SELECT IFNULL(SUM(v.stock_quantity), 0)
         FROM variants v
         JOIN products p ON p.id = v.product_id
         WHERE p.has_variant = 1) AS stock
      ''');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> countProducts() async {
    final db = await DBProvider.instance.database;
    final result = await db.rawQuery('SELECT COUNT(*) AS count FROM products');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  String _buildDateRangeWhereClause(
    List<Object?> args, {
    DateTime? startDate,
    DateTime? endDate,
    String column = 'created_at',
  }) {
    final where = <String>[];

    if (startDate != null) {
      final normalized = DateTime(
        startDate.year,
        startDate.month,
        startDate.day,
      );
      where.add('substr($column, 1, 10) >= ?');
      args.add(_formatSqlDate(normalized));
    }

    if (endDate != null) {
      final normalized = DateTime(endDate.year, endDate.month, endDate.day);
      where.add('substr($column, 1, 10) <= ?');
      args.add(_formatSqlDate(normalized));
    }

    if (where.isEmpty) {
      return '';
    }

    return 'WHERE ${where.join(' AND ')}';
  }

  String _formatSqlDate(DateTime value) {
    final year = value.year.toString().padLeft(4, '0');
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  /// Totals of each day, or of each hour, in which something happened.
  Future<Map<DateTime, DashboardTotals>> totalsByTime(
    DateTime? start,
    DateTime? end, {
    bool byHour = false,
  }) async {
    final db = await DBProvider.instance.database;
    // `2026-12-28 11`, or with a `T`: both have the hour at the same place.
    final length = byHour ? 13 : 10;
    final totals = <DateTime, DashboardTotals>{};

    Future<void> add(
      String table,
      String column,
      String values,
      DashboardTotals Function(Map<String, Object?> row) read, {
      String filter = '',
    }) async {
      final args = <Object?>[];
      final where = _buildDateRangeWhereClause(
        args,
        startDate: start,
        endDate: end,
        column: column,
      );
      final rows = await db.rawQuery('''
        SELECT substr($column, 1, $length) AS bucket, $values
        FROM $table
        ${where.isEmpty ? 'WHERE 1 = 1' : where} $filter
        GROUP BY bucket
        ''', args);
      for (final row in rows) {
        final bucket = row['bucket'] as String?;
        final day = DateTime.tryParse(
          bucket?.split(RegExp('[ T]')).first ?? '',
        );
        if (bucket == null || day == null) continue;
        final hour = bucket.length > 11
            ? int.tryParse(bucket.substring(11))
            : 0;
        final time = DateTime(day.year, day.month, day.day, hour ?? 0);
        totals[time] = (totals[time] ?? const DashboardTotals()) + read(row);
      }
    }

    double number(Object? value) => (value as num?)?.toDouble() ?? 0;

    await add(
      'orders',
      'created_at',
      'COUNT(*) AS orders, SUM(total_price) AS sales',
      (row) => DashboardTotals(
        orders: number(row['orders']),
        sales: number(row['sales']),
      ),
    );
    await add(
      'order_products op JOIN orders o ON o.id = op.order_id '
          'JOIN $paidShares s ON s.order_id = o.id',
      'o.created_at',
      'SUM($netProfit) AS profit',
      (row) => DashboardTotals(profit: number(row['profit'])),
    );
    await add(
      'expanses',
      'created_at',
      'SUM(amount) AS expenses',
      (row) => DashboardTotals(expenses: number(row['expenses'])),
      filter: "AND transaction_type = 'expense'",
    );
    return totals;
  }

  /// The products that sold the most pieces.
  Future<List<BestSeller>> bestSellers(
    DateTime? start,
    DateTime? end, {
    int limit = 5,
  }) async {
    final db = await DBProvider.instance.database;
    final args = <Object?>[];
    final where = _buildDateRangeWhereClause(
      args,
      startDate: start,
      endDate: end,
      column: 'o.created_at',
    );
    final rows = await db.rawQuery('''
      SELECT
        p.id, p.name,
        SUM(op.quantity * op.conversion_rate) AS quantity,
        SUM(op.price * op.quantity) AS sales
      FROM order_products op
      JOIN orders o ON o.id = op.order_id
      JOIN products p ON p.id = op.product_id
      $where
      GROUP BY p.id
      HAVING SUM(op.quantity) > 0
      ORDER BY sales DESC, quantity DESC
      LIMIT $limit
      ''', args);

    return [
      for (final row in rows)
        BestSeller(
          productId: row['id'] as int,
          name: row['name'] as String,
          quantity: (row['quantity'] as num).round(),
          sales: (row['sales'] as num).toDouble(),
        ),
    ];
  }
}
