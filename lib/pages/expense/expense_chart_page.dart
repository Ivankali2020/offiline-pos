import 'package:abpos/controllers/expense_controller.dart';
import 'package:abpos/models/expense.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/date_range.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_bar_chart.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_filters.dart';
import 'package:abpos/widgets/app_loading.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Expenses of a year by month and by category, or of all years. Opened from
/// the Expenses page, and goes back there to show what is behind a number.
class ExpenseChartPage extends StatefulWidget {
  const ExpenseChartPage({super.key});

  @override
  State<ExpenseChartPage> createState() => _ExpenseChartPageState();
}

class _ExpenseChartPageState extends State<ExpenseChartPage> {
  final _controller = Get.find<ExpenseController>();

  /// Null for all years.
  late int? _year = _findYears().firstOrNull;

  static int? _yearOf(Expense expense) =>
      DateTime.tryParse(expense.createdAt ?? '')?.year;

  /// The years that have expenses, newest first.
  List<int> _findYears() =>
      _controller.expenses.map(_yearOf).nonNulls.toSet().toList()
        ..sort((a, b) => b.compareTo(a));

  /// The days that the page shows, or those of one [month].
  DateRange _rangeOf(int? year, [int? month]) => year == null
      ? DateRange.all
      : DateRange(
          start: DateTime(year, month ?? 1, 1),
          end: DateTime(year, (month ?? 12) + 1, 0),
          preset: DateRangePreset.custom,
        );

  void _showExpenses(DateRange range, {int? categoryId}) {
    _controller.dateRange.value = range;
    _controller.categoryId.value = categoryId;
    _controller.type.value = null;
    Get.back<void>();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // [_year] is chosen the first time it is read, so not before that.
      if (_controller.isLoading.value) {
        return AppPage(
          title: 'expense_charts'.tr,
          summary: const AppSummary([], isLoading: true),
          body: const AppLoading(skeleton: _ChartSkeleton(), child: null),
        );
      }

      final years = _findYears();
      final expenses = _controller.expenses
          .where((expense) => _year == null || _yearOf(expense) == _year)
          .toList();

      return AppPage(
        title: 'expense_charts'.tr,
        summary: AppSummary([
          formatCount('expense', expenses.length),
          formatMoney(_sum(expenses)),
        ]),
        body: years.isEmpty
            ? AppEmptyState(
                icon: LucideIcons.chartColumn,
                message: 'no_expense_data'.tr,
              )
            : ListView(
                padding: const EdgeInsets.all(AppSpace.lg),
                children: [
                  if (years.length > 1) ...[
                    _buildYears(years),
                    const SizedBox(height: AppSpace.md),
                  ],
                  _buildTrend(expenses, years),
                  const SizedBox(height: AppSpace.md),
                  _buildCategories(expenses),
                ],
              ),
      );
    });
  }

  Widget _buildYears(List<int> years) {
    return AppChipRow(
      chips: [
        for (final year in [...years, null])
          ChoiceChip(
            label: Text(year == null ? 'all'.tr : '$year'),
            selected: _year == year,
            onSelected: (_) => setState(() => _year = year),
          ),
      ],
    );
  }

  Widget _buildTrend(List<Expense> expenses, List<int> years) {
    final year = _year;
    // Without gaps, so that a year without expenses shows as empty.
    final periods = year == null
        ? [for (var y = years.last; y <= years.first; y++) _rangeOf(y)]
        : [for (var month = 1; month <= 12; month++) _rangeOf(year, month)];
    final bars = [
      for (final period in periods) _bar(period, _within(period, expenses)),
    ];

    return AppSection(
      title: year == null ? 'yearly_trend'.tr : 'monthly_trend'.tr,
      child: AppBarChart(
        bars: bars,
        actionOf: (index) => bars[index].value == 0
            ? null
            : TextButton(
                onPressed: () => _showExpenses(periods[index]),
                child: Text('view_expenses'.tr),
              ),
      ),
    );
  }

  static List<Expense> _within(DateRange period, List<Expense> expenses) {
    final isInPeriod = period.toTextFilter();
    return expenses.where((expense) => isInPeriod(expense.createdAt)).toList();
  }

  ChartBar _bar(DateRange period, List<Expense> expenses) {
    final amount = _sum(expenses);
    final start = period.start!;
    final isYear = _year == null;

    return ChartBar(
      value: amount,
      text: formatMoney(amount),
      name: isYear ? '${start.year}' : formatMonth(start),
      axisName: isYear ? '${start.year}' : DateFormat('MMM').format(start),
      note: formatCount('expense', expenses.length),
    );
  }

  Widget _buildCategories(List<Expense> expenses) {
    final names = {
      for (final expense in expenses) expense.categoryId: expense.categoryName,
    };
    final totals = ExpenseController.totalsByCategory(expenses).entries.toList()
      ..sort((a, b) => b.value.amount.compareTo(a.value.amount));
    final sum = _sum(expenses);
    final highest = totals.firstOrNull?.value.amount ?? 0;

    return AppSection(
      title: 'category_breakdown'.tr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final MapEntry(key: id, value: total) in totals)
            _CategoryRow(
              name: names[id] ?? 'uncategorized'.tr,
              amount: total.amount,
              share: sum == 0 ? 0 : total.amount / sum,
              length: highest == 0 ? 0 : total.amount / highest,
              onTap: () => _showExpenses(_rangeOf(_year), categoryId: id),
            ),
        ],
      ),
    );
  }

  static double _sum(Iterable<Expense> expenses) =>
      expenses.fold(0.0, (sum, expense) => sum + expense.amount);
}

/// In the place of the chart and the categories.
class _ChartSkeleton extends StatelessWidget {
  const _ChartSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpace.lg),
      children: const [
        AppCard(
          padding: EdgeInsets.all(AppSpace.lg),
          child: SkeletonBox(height: 280),
        ),
        SizedBox(height: AppSpace.md),
        AppCard(
          padding: EdgeInsets.all(AppSpace.lg),
          child: SkeletonRows(count: 5),
        ),
      ],
    );
  }
}

/// A category with a bar that compares it with the highest one.
class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.name,
    required this.amount,
    required this.share,
    required this.length,
    required this.onTap,
  });

  final String name;
  final double amount;

  /// Part of all expenses, 0 to 1.
  final double share;

  /// Length of the bar, 0 to 1.
  final double length;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final percent = share * 100;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.sm,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body,
                  ),
                ),
                const SizedBox(width: AppSpace.md),
                Text(formatMoney(amount), style: AppText.strong),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: length.clamp(0.01, 1),
                      child: Container(
                        height: 8,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: 48,
                  child: Text(
                    percent > 0 && percent < 1 ? '<1%' : '${percent.round()}%',
                    textAlign: TextAlign.end,
                    style: AppText.detail,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
