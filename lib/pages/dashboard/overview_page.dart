import 'dart:math';

import 'package:abpos/controllers/dashboard_controller.dart';
import 'package:abpos/controllers/expense_controller.dart';
import 'package:abpos/data/repositories/dashboard_repository.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_details.dart';
import 'package:abpos/widgets/app_filters.dart';
import 'package:abpos/widgets/app_loading.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// What the shop sold and earned in the chosen dates, and what it has now.
class OverviewPage extends StatefulWidget {
  const OverviewPage({super.key});

  @override
  State<OverviewPage> createState() => _OverviewPageState();
}

class _OverviewPageState extends State<OverviewPage> {
  final _controller = Get.find<DashboardController>();

  @override
  void initState() {
    super.initState();
    // "Today" may have been chosen yesterday.
    _controller.loadOverview();
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'overview'.tr,
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.lg),
        children: [
          Obx(
            () => AppDateChips(
              range: _controller.overviewRange.value,
              onChanged: _controller.showOverviewRange,
              hasAll: true,
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          Obx(() {
            final totals = _controller.overview.value;
            return AppLoading(
              skeleton: const _OverviewSkeleton(),
              child: totals == null ? null : _buildTotals(totals),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildTotals(OverviewTotals totals) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.sm,
      children: [
        AppStatGrid({
          'total_sales'.tr: formatMoney(totals.sales),
          'orders'.tr: formatNumber(totals.orders),
          'total_tax'.tr: formatMoney(totals.tax),
        }),
        _ProfitSection(totals: totals, onOpenExpenses: _openExpenses),
        AppSection(
          title: 'stock_now'.tr,
          child: AppDetails({
            'total_products'.tr: formatNumber(totals.products),
            'pieces_in_stock'.tr: formatNumber(totals.stock.pieces),
            'stock_buy_value'.tr: formatMoney(totals.stock.buyValue),
            'stock_sell_value'.tr: formatMoney(totals.stock.sellValue),
          }),
        ),
      ],
    );
  }

  /// Shows the expenses of [type] in the same dates.
  void _openExpenses(String type) {
    Get.find<ExpenseController>()
      ..dateRange.value = _controller.overviewRange.value
      ..type.value = type
      ..categoryId.value = null;
    Get.toNamed(AppRoutes.expenses);
  }
}

/// How the profit comes about: what was earned, less what was spent. A bar shows
/// how big each amount is next to the others.
class _ProfitSection extends StatelessWidget {
  const _ProfitSection({required this.totals, required this.onOpenExpenses});

  final OverviewTotals totals;

  /// Called with one of `Expense.types`.
  final ValueChanged<String> onOpenExpenses;

  static Color _colorOf(double amount) => switch (amount) {
    > 0 => AppColors.success,
    < 0 => AppColors.danger,
    _ => AppColors.text,
  };

  @override
  Widget build(BuildContext context) {
    final OverviewTotals(
      :grossProfit,
      :lostReturns,
      :expenses,
      :capital,
      :drawings,
    ) = totals;

    return AppSection(
      title: 'profit'.tr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildPart('gross_profit', grossProfit),
          if (lostReturns != 0) _buildPart('lost_returns', -lostReturns),
          if (expenses != 0)
            _buildPart('expenses', -expenses, expenseType: 'expense'),
          if (capital != 0)
            _buildPart('capital', -capital, expenseType: 'capital'),
          const Divider(height: AppSpace.xl),
          _buildResult('actual_profit', totals.actualProfit),
          if (drawings != 0) ...[
            const SizedBox(height: AppSpace.sm),
            _buildPart('drawing', -drawings, expenseType: 'drawing'),
            const Divider(height: AppSpace.xl),
            _buildResult('profit_after_drawings', totals.profitAfterDrawings),
          ],
        ],
      ),
    );
  }

  Widget _buildPart(String label, double amount, {String? expenseType}) {
    final biggest = [
      totals.grossProfit.abs(),
      totals.lostReturns,
      totals.expenses,
      totals.capital,
      totals.drawings,
    ].reduce(max);
    final color = _colorOf(amount);

    return InkWell(
      onTap: expenseType == null ? null : () => onOpenExpenses(expenseType),
      borderRadius: BorderRadius.circular(AppSpace.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
        child: Column(
          spacing: AppSpace.sm,
          children: [
            Row(
              children: [
                Expanded(child: Text(label.tr, style: AppText.body)),
                const SizedBox(width: AppSpace.md),
                Text(
                  formatSigned(amount),
                  style: AppText.strong.copyWith(color: color),
                ),
              ],
            ),
            LinearProgressIndicator(
              value: biggest <= 0 ? 0 : amount.abs() / biggest,
              minHeight: 6,
              borderRadius: BorderRadius.circular(3),
              color: color,
              backgroundColor: color.withValues(alpha: 0.12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResult(String label, double amount) {
    return Row(
      children: [
        Expanded(child: Text(label.tr, style: AppText.strong)),
        const SizedBox(width: AppSpace.md),
        Text(
          formatMoney(amount),
          style: AppText.title.copyWith(color: _colorOf(amount)),
        ),
      ],
    );
  }
}

/// In the place of the numbers.
class _OverviewSkeleton extends StatelessWidget {
  const _OverviewSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.sm,
      children: [
        SkeletonStats(count: 3),
        AppCard(
          padding: EdgeInsets.all(AppSpace.lg),
          child: SkeletonRows(count: 4),
        ),
      ],
    );
  }
}
