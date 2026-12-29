import 'package:abpos/controllers/dashboard_controller.dart';
import 'package:abpos/data/repositories/expense_repository.dart';
import 'package:abpos/models/expense.dart';
import 'package:abpos/utils/date_range.dart';
import 'package:get/get.dart';

typedef ExpenseTotals = ({int count, double amount});

class ExpenseController extends GetxController {
  final ExpenseRepository _repository = ExpenseRepository();
  final RxList<Expense> expenses = <Expense>[].obs;
  final RxBool isLoading = true.obs;
  final RxString searchQuery = ''.obs;
  final Rx<DateRange> dateRange = DateRange.all.obs;

  /// One of [Expense.types], or null for all.
  final Rxn<String> type = Rxn<String>();

  /// Null for all categories.
  final Rxn<int> categoryId = Rxn<int>();

  @override
  void onInit() {
    super.onInit();
    loadExpenses();
  }

  List<Expense> get filteredExpenses {
    final query = searchQuery.value.trim().toLowerCase();
    bool matches(String? value) =>
        value?.toLowerCase().contains(query) ?? false;
    final isInRange = dateRange.value.toTextFilter();
    final type = this.type.value;
    final categoryId = this.categoryId.value;

    return expenses
        .where(
          (expense) =>
              isInRange(expense.createdAt) &&
              (type == null || expense.transactionType == type) &&
              (categoryId == null || expense.categoryId == categoryId) &&
              (query.isEmpty ||
                  matches(expense.categoryName) ||
                  matches(expense.paymentMethod) ||
                  matches(expense.description)),
        )
        .toList();
  }

  /// Number and sum of [expenses] for the id of each category that has some.
  static Map<int, ExpenseTotals> totalsByCategory(Iterable<Expense> expenses) {
    final totals = <int, ExpenseTotals>{};
    for (final expense in expenses) {
      final before = totals[expense.categoryId] ?? (count: 0, amount: 0.0);
      totals[expense.categoryId] = (
        count: before.count + 1,
        amount: before.amount + expense.amount,
      );
    }
    return totals;
  }

  Future<void> loadExpenses() async {
    try {
      final items = await _repository.findAll();
      dateRange.value = dateRange.value.upToDate;
      expenses.assignAll(items);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> addExpense(Expense expense) async {
    await _repository.insert(expense);
    await _reload();
  }

  Future<void> updateExpense(Expense expense) async {
    await _repository.update(expense);
    await _reload();
  }

  Future<void> deleteExpense(int id) async {
    await _repository.delete(id);
    await _reload();
  }

  Future<void> _reload() async {
    await loadExpenses();
    if (Get.isRegistered<DashboardController>()) {
      await Get.find<DashboardController>().loadMetrics();
    }
  }
}
