import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/data/repositories/paid_shares.dart';
import 'package:abpos/data/repositories/stock_repository.dart';
import 'package:abpos/utils/date_range.dart';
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

/// How many base units there are, and what they are worth at both prices.
typedef StockValue = ({int pieces, double buyValue, double sellValue});

/// The numbers of the Overview page.
class OverviewTotals {
  const OverviewTotals({
    required this.sales,
    required this.orders,
    required this.tax,
    required this.grossProfit,
    required this.lostReturns,
    required this.expenses,
    required this.capital,
    required this.drawings,
    required this.products,
    required this.stock,
  });

  final double sales;
  final int orders;
  final double tax;
  final double grossProfit;

  /// Refunds of products that did not go back to the stock.
  final double lostReturns;
  final double expenses;
  final double capital;
  final double drawings;

  /// What the shop has now, whatever the dates are.
  final int products;
  final StockValue stock;

  double get actualProfit => grossProfit - lostReturns - expenses - capital;
  double get profitAfterDrawings => actualProfit - drawings;
}

class DashboardRepository {
  Future<OverviewTotals> overview(DateRange range) async {
    final expenses = await totalExpenses(range);
    final capital = await totalCapital(range);

    return OverviewTotals(
      sales: await totalSales(range),
      orders: await countOrders(range),
      tax: await totalTax(range),
      grossProfit: await totalProfit(range),
      lostReturns: await totalReturnAmount(range),
      expenses: expenses,
      capital: capital,
      drawings: await totalAllExpenses(range) - expenses - capital,
      products: await countProducts(),
      stock: await stockValue(),
    );
  }

  /// The sum of [value] over the rows of [table] with a [date] in [range].
  Future<double> _sum(
    String value,
    String table,
    DateRange range, {
    String date = 'created_at',
    String filter = '',
  }) async {
    final db = await DBProvider.instance.database;
    final args = <Object?>[];
    final where = _buildDateRangeWhereClause(
      args,
      startDate: range.start,
      endDate: range.end,
      column: date,
    );
    final rows = await db.rawQuery('''
      SELECT IFNULL(SUM($value), 0) AS total
      FROM $table
      ${where.isEmpty ? 'WHERE 1 = 1' : where} $filter
      ''', args);
    return (rows.single['total'] as num).toDouble();
  }

  Future<int> countOrders([DateRange range = DateRange.all]) async =>
      (await _sum('1', 'orders', range)).toInt();

  Future<double> totalSales([DateRange range = DateRange.all]) =>
      _sum('total_price', 'orders', range);

  /// A return does not lower it, because the tax is not refunded.
  Future<double> totalTax([DateRange range = DateRange.all]) =>
      _sum('tax_price', 'orders', range);

  Future<double> totalProfit([DateRange range = DateRange.all]) => _sum(
    netProfit,
    'order_products op JOIN orders o ON o.id = op.order_id '
    'JOIN $paidShares s ON s.order_id = o.id',
    range,
    date: 'o.created_at',
  );

  Future<double> totalExpenses([DateRange range = DateRange.all]) => _sum(
    'amount',
    'expanses',
    range,
    filter: "AND transaction_type = 'expense'",
  );

  Future<double> totalCapital([DateRange range = DateRange.all]) => _sum(
    'amount',
    'expanses',
    range,
    filter: "AND transaction_type = 'capital'",
  );

  /// With the capital and the drawings.
  Future<double> totalAllExpenses([DateRange range = DateRange.all]) =>
      _sum('amount', 'expanses', range);

  /// Only of products that did not go back to the stock.
  Future<double> totalReturnAmount([DateRange range = DateRange.all]) => _sum(
    'rp.total_refund_amount',
    'order_return_products rp JOIN order_returns r ON r.id = rp.order_return_id',
    range,
    date: 'r.created_at',
    filter: 'AND rp.is_restocked = 0',
  );

  /// Everything in stock. A batch can have other prices than its product.
  Future<StockValue> stockValue() async {
    final db = await DBProvider.instance.database;
    final stock = await StockRepository.usesBatches(db)
        ? '''
          SELECT quantity_left AS quantity, buy_price, sell_price
          FROM product_batches
          '''
        : '''
          SELECT stock_quantity AS quantity, buy_price, sell_price
          FROM products WHERE has_variant = 0
          UNION ALL
          SELECT v.stock_quantity, v.buy_price, v.sell_price
          FROM variants v
          JOIN products p ON p.id = v.product_id
          WHERE p.has_variant = 1
          ''';
    final rows = await db.rawQuery('''
      SELECT
        IFNULL(SUM(quantity), 0) AS pieces,
        IFNULL(SUM(quantity * buy_price), 0) AS buy_value,
        IFNULL(SUM(quantity * sell_price), 0) AS sell_value
      FROM ($stock)
      ''');
    final row = rows.single;
    return (
      pieces: row['pieces'] as int,
      buyValue: (row['buy_value'] as num).toDouble(),
      sellValue: (row['sell_value'] as num).toDouble(),
    );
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
