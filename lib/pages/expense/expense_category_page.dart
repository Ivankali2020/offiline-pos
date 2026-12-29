import 'package:abpos/controllers/expense_category_controller.dart';
import 'package:abpos/controllers/expense_controller.dart';
import 'package:abpos/models/expense_category.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:abpos/widgets/app_list_view.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:abpos/widgets/confirm_delete.dart';
import 'package:abpos/widgets/form/name_form.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// All expense categories with what was spent on each. Opened with
/// `{'isPicker': true}`, tapping one returns it.
class ExpenseCategoryPage extends StatelessWidget {
  const ExpenseCategoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ExpenseCategoryController>();
    final arguments = ModalRoute.of(context)?.settings.arguments;
    final isPicker = arguments is Map && arguments['isPicker'] == true;

    return AppPage(
      title: 'expense_categories'.tr,
      search: AppSearch(
        hint: 'search_expense_categories'.tr,
        onChanged: (value) => controller.searchQuery.value = value,
      ),
      onAdd: () => _edit(context, controller),
      body: Obx(() {
        final totals = ExpenseController.totalsByCategory(
          Get.find<ExpenseController>().expenses,
        );

        return AppListView(
          items: controller.filteredCategories.toList(),
          isLoading: controller.isLoading.value,
          onRefresh: controller.loadCategories,
          empty: AppEmptyState(
            icon: LucideIcons.tags,
            message: controller.categories.isEmpty
                ? 'no_expense_categories'.tr
                : 'no_results'.tr,
          ),
          itemBuilder: (category) {
            final total = totals[category.id];
            return AppListTile(
              title: category.name,
              detail: total == null
                  ? null
                  : formatCount('expense', total.count),
              value: total == null ? null : formatMoney(total.amount),
              onTap: isPicker
                  ? () => Get.back(result: category)
                  : () => _edit(context, controller, category),
              menu: [
                AppMenuItem.edit(() => _edit(context, controller, category)),
                AppMenuItem.delete(
                  () => confirmDelete(
                    context,
                    title: 'delete_expense_category'.tr,
                    name: category.name,
                    onConfirm: () => controller.deleteCategory(category.id!),
                  ),
                ),
              ],
            );
          },
        );
      }),
    );
  }

  void _edit(
    BuildContext context,
    ExpenseCategoryController controller, [
    ExpenseCategory? category,
  ]) {
    NameForm.show(
      context,
      title: category == null
          ? 'add_expense_category'.tr
          : 'edit_expense_category'.tr,
      name: category?.name,
      hasDescription: false,
      onSave: (name, _) {
        final now = DateTime.now().toIso8601String();
        final saved = ExpenseCategory(
          id: category?.id,
          name: name,
          icon: category?.icon,
          createdAt: category?.createdAt ?? now,
          updatedAt: now,
        );
        return category == null
            ? controller.addCategory(saved)
            : controller.updateCategory(saved);
      },
    );
  }
}
