import 'package:abpos/data/local/pos_schema.dart';
import 'package:abpos/utils/date_range.dart';
import 'package:abpos/utils/formatters.dart';

/// Which orders, or products of orders, a list shows. Two filters with the same
/// text and days are equal.
typedef OrderFilter = ({String query, DateTime? start, DateTime? end});

/// SQL for the time of an order `o`. Seed rows have a space where the app writes
/// a `T`. It must stay the expression of the index in [createOrderIndexes], or
/// SQLite sorts all orders for every page.
const orderTime = "replace(o.created_at, 'T', ' ')";

/// SQL for the day of an order `o`, as [dayOf] returns it.
const orderDay = "substr(IFNULL(o.created_at, ''), 1, 10)";

/// SQL for the name of an order line, with `products` joined as `p` and
/// `variants` as `v`: `AAA Shirt (Red)`.
const orderLineLabel =
    "TRIM(p.name) || IFNULL(' (' || NULLIF(TRIM(v.name), '') || ')', '')";

/// The day in a `created_at` text.
String dayOf(String? createdAt) {
  final text = createdAt ?? '';
  return text.length > 10 ? text.substring(0, 10) : text;
}

OrderFilter orderFilter(String query, DateRange range) =>
    (query: query.trim(), start: range.start, end: range.end);

extension OrderFilterSql on OrderFilter {
  /// The condition for an order `o`, and its arguments. The text is searched in
  /// each of [columns], which are SQL expressions. Rows without an order have
  /// their own [time].
  (String, List<Object?>) toSql(
    List<String> columns, {
    String time = orderTime,
  }) {
    final start = this.start, end = this.end;
    final conditions = <String>['1'];
    final arguments = <Object?>[];

    if (start != null) {
      conditions.add('$time >= ?');
      arguments.add(formatDateInput(start));
    }
    if (end != null) {
      // Before the next day, so that the time of the last day does not matter.
      conditions.add('$time < ?');
      arguments.add(
        formatDateInput(DateTime(end.year, end.month, end.day + 1)),
      );
    }
    if (query.isNotEmpty) {
      // `%` and `_` stand for other characters in LIKE.
      final text = query.replaceAllMapped(
        RegExp(r'[\\%_]'),
        (match) => '\\${match[0]}',
      );
      conditions.add(
        '(${columns.map((column) => "$column LIKE ? ESCAPE '\\'").join(' OR ')})',
      );
      arguments.addAll(List.filled(columns.length, '%$text%'));
    }
    return (conditions.join(' AND '), arguments);
  }
}
