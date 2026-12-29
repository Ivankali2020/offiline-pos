import 'package:abpos/controllers/expense_category_controller.dart';
import 'package:abpos/controllers/expense_controller.dart';
import 'package:abpos/models/expense.dart';
import 'package:abpos/pages/expense/expense_filter_sheet.dart';
import 'package:abpos/pages/expense/expense_form.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_date_list.dart';
import 'package:abpos/widgets/app_filters.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_record_card.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:abpos/widgets/confirm_delete.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// All expenses. Opened with `{'openForm': true}`, it starts with a new one.
class ExpensePage extends StatefulWidget {
  const ExpensePage({super.key});

  @override
  State<ExpensePage> createState() => _ExpensePageState();
}

class _ExpensePageState extends State<ExpensePage> {
  final _controller = Get.find<ExpenseController>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final arguments = ModalRoute.of(context)?.settings.arguments;
      if (arguments is Map && arguments['openForm'] == true) {
        ExpenseForm.show(context);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'expenses'.tr,
      summary: Obx(
        () => AppSummary(
          _describe(_controller.filteredExpenses),
          isLoading: _controller.isLoading.value,
        ),
      ),
      search: AppSearch(
        hint: 'search_expenses'.tr,
        onChanged: (value) => _controller.searchQuery.value = value,
      ),
      actions: [
        IconButton(
          tooltip: 'expense_charts'.tr,
          onPressed: () => Get.toNamed(AppRoutes.expenseCharts),
          icon: const Icon(LucideIcons.chartColumn, size: 20),
        ),
        Obx(
          () => AppFilterButton(
            count: [
              _controller.type.value,
              _controller.categoryId.value,
            ].nonNulls.length,
            onPressed: () => ExpenseFilterSheet.show(context),
          ),
        ),
      ],
      onAdd: () => ExpenseForm.show(context),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Obx(
            () => AppDateChips(
              range: _controller.dateRange.value,
              onChanged: (range) => _controller.dateRange.value = range,
              hasAll: true,
              padding: const EdgeInsets.fromLTRB(
                AppSpace.lg,
                AppSpace.md,
                AppSpace.lg,
                0,
              ),
            ),
          ),
          Obx(_buildActiveFilters),
          Expanded(
            child: Obx(
              () => AppDateList(
                items: _controller.filteredExpenses,
                isLoading: _controller.isLoading.value,
                dateOf: (expense) => expense.createdAt,
                describe: _describe,
                onRefresh: _controller.loadExpenses,
                empty: AppEmptyState(
                  icon: LucideIcons.receipt,
                  message: _controller.expenses.isEmpty
                      ? 'no_expense_data'.tr
                      : 'no_expenses_found'.tr,
                ),
                itemBuilder: (expense) => _ExpenseCard(expense: expense),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveFilters() {
    final type = _controller.type.value;
    final categoryId = _controller.categoryId.value;
    final category = Get.find<ExpenseCategoryController>().categories
        .firstWhereOrNull((category) => category.id == categoryId);

    return AppActiveFilters(
      filters: {
        if (type != null)
          '${'transaction_type'.tr}: ${type.tr}': () =>
              _controller.type.value = null,
        if (categoryId != null)
          '${'category_singular'.tr}: ${category?.name ?? '-'}': () =>
              _controller.categoryId.value = null,
      },
    );
  }

  /// `2 expenses`, `90,000 Ks`.
  static List<String> _describe(List<Expense> expenses) => [
    formatCount('expense', expenses.length),
    formatMoney(expenses.fold(0.0, (sum, expense) => sum + expense.amount)),
  ];
}

class _ExpenseCard extends StatelessWidget {
  const _ExpenseCard({required this.expense});

  final Expense expense;

  @override
  Widget build(BuildContext context) {
    final time = DateTime.tryParse(expense.createdAt ?? '');
    final description = expense.description?.trim() ?? '';
    final category = expense.categoryName ?? 'uncategorized'.tr;

    return AppRecordCard(
      title: category,
      badge: AppBadge(expense.transactionType.tr, color: AppColors.muted),
      facts: [
        if (time != null) AppFact(LucideIcons.clock, formatTime(time)),
        if (description.isNotEmpty)
          AppFact(LucideIcons.stickyNote, description),
      ],
      details: [AppFact(LucideIcons.wallet, expense.paymentMethod)],
      amount: formatMoney(expense.amount),
      onTap: () => ExpenseForm.show(context, expense),
      menu: [
        AppMenuItem.edit(() => ExpenseForm.show(context, expense)),
        AppMenuItem.delete(
          () => confirmDelete(
            context,
            title: 'delete_expense'.tr,
            name: '$category · ${formatMoney(expense.amount)}',
            onConfirm: () =>
                Get.find<ExpenseController>().deleteExpense(expense.id!),
          ),
        ),
      ],
    );
  }
}
