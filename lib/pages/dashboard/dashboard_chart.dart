import 'package:abpos/controllers/dashboard_controller.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_bar_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart' show DateFormat;

/// Bars of one [metric] over the chosen period.
class DashboardChart extends StatelessWidget {
  const DashboardChart({
    super.key,
    required this.buckets,
    required this.metric,
    required this.onOpenOrders,
  });

  final List<DashboardBucket> buckets;
  final DashboardMetric metric;

  /// Shows the orders behind a bar.
  final ValueChanged<DashboardBucket> onOpenOrders;

  @override
  Widget build(BuildContext context) {
    return AppBarChart(
      series: metric,
      bars: [for (final bucket in buckets) _bar(bucket)],
      actionOf: (index) => buckets[index].totals.orders > 0
          ? TextButton(
              onPressed: () => onOpenOrders(buckets[index]),
              child: Text('view_orders'.tr),
            )
          : null,
    );
  }

  ChartBar _bar(DashboardBucket bucket) {
    final value = metric.of(bucket.totals);
    final orders = formatCount('order', bucket.totals.orders.round());
    final isOrders = metric == DashboardMetric.orders;

    return ChartBar(
      value: value,
      text: isOrders ? orders : formatMoney(value),
      name: _describe(bucket),
      note: isOrders ? null : orders,
      axisName: DateFormat(switch (bucket.size) {
        DashboardBucketSize.hour => 'h a',
        DashboardBucketSize.month => 'MMM yyyy',
        _ => 'd MMM',
      }).format(bucket.start),
    );
  }

  static String _describe(DashboardBucket bucket) {
    final start = bucket.start;
    return switch (bucket.size) {
      DashboardBucketSize.hour =>
        '${DateFormat('h a').format(start)} - '
            '${DateFormat('h a').format(start.add(const Duration(hours: 1)))}',
      DashboardBucketSize.day => formatDate(start),
      DashboardBucketSize.week =>
        '${DateFormat('d MMM').format(start)} - '
            '${DateFormat('d MMM yyyy').format(bucket.end)}',
      DashboardBucketSize.month => DateFormat('MMM yyyy').format(start),
    };
  }
}
