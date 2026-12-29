import 'package:abpos/controllers/dashboard_controller.dart';
import 'package:abpos/data/repositories/dashboard_repository.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

extension DashboardMetricText on DashboardMetric {
  String get label => switch (this) {
    DashboardMetric.sales => 'total_sales'.tr,
    DashboardMetric.profit => 'gross_profit'.tr,
    DashboardMetric.orders => 'orders'.tr,
    DashboardMetric.expenses => 'expenses'.tr,
  };

  String format(double value) =>
      this == DashboardMetric.orders ? formatNumber(value) : formatMoney(value);
}

/// One number of the period. Tapping it shows that number in the chart.
class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.metric,
    required this.totals,
    required this.previous,
    required this.previousLabel,
    required this.isSelected,
    required this.onTap,
  });

  final DashboardMetric metric;
  final DashboardTotals totals;

  /// Null when there is nothing to compare with.
  final DashboardTotals? previous;
  final String previousLabel;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final value = metric.of(totals);

    return Semantics(
      button: true,
      selected: isSelected,
      child: AppCard(
        isSelected: isSelected,
        onTap: onTap,
        padding: const EdgeInsets.all(AppSpace.lg),
        child: Column(
          spacing: AppSpace.sm,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              metric.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.detail,
            ),
            // Amounts must never be cut off, so long ones shrink instead.
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(metric.format(value), style: AppText.title),
            ),
            ?_buildChange(value),
          ],
        ),
      ),
    );
  }

  Widget? _buildChange(double value) {
    final previous = this.previous;
    if (previous == null) return null;

    // No percentage of zero, but the card keeps the height of the others.
    final before = metric.of(previous);
    if (before == 0) return const SizedBox(height: 18);

    final percent = ((value - before) / before.abs() * 100).round();
    final isGood = metric == DashboardMetric.expenses
        ? percent <= 0
        : percent >= 0;
    final color = percent == 0
        ? AppColors.muted
        : isGood
        ? AppColors.success
        : AppColors.danger;

    return SizedBox(
      height: 18,
      child: Row(
        children: [
          if (percent != 0)
            Icon(
              percent > 0 ? LucideIcons.arrowUp : LucideIcons.arrowDown,
              size: 14,
              color: color,
            ),
          Text(
            percent.abs() > 999 ? '999%+' : '${percent.abs()}%',
            style: AppText.badge.copyWith(color: color),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              'than_period'.trParams({'period': previousLabel.toLowerCase()}),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.badge.copyWith(
                color: AppColors.muted,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
