import 'package:abpos/controllers/expense_category_controller.dart';
import 'package:abpos/controllers/expense_controller.dart';
import 'package:abpos/models/expense.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:abpos/widgets/form/custom_dropdown_field.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Filters the expenses by type and category. Dates have their own chips.
class ExpenseFilterSheet extends StatefulWidget {
  const ExpenseFilterSheet({super.key});

  static Future<void> show(BuildContext context) {
    return AppBottomSheet.show<void>(
      context,
      title: 'filter'.tr,
      trailing: Builder(
        builder: (context) => TextButton(
          onPressed: () {
            final controller = Get.find<ExpenseController>();
            controller.type.value = null;
            controller.categoryId.value = null;
            Navigator.pop(context);
          },
          child: Text('reset'.tr),
        ),
      ),
      child: const ExpenseFilterSheet(),
    );
  }

  @override
  State<ExpenseFilterSheet> createState() => _ExpenseFilterSheetState();
}

class _ExpenseFilterSheetState extends State<ExpenseFilterSheet> {
  final _controller = Get.find<ExpenseController>();
  final _categories = Get.find<ExpenseCategoryController>().categories;

  late String? _type = _controller.type.value;

  // A category that was deleted meanwhile is not in the list.
  late int? _categoryId = _categories
      .firstWhereOrNull(
        (category) => category.id == _controller.categoryId.value,
      )
      ?.id;

  void _apply() {
    _controller.type.value = _type;
    _controller.categoryId.value = _categoryId;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.xl,
      children: [
        CustomDropdownField<String?>(
          label: 'transaction_type'.tr,
          value: _type,
          items: [
            DropdownMenuItem(value: null, child: Text('all'.tr)),
            for (final type in Expense.types)
              DropdownMenuItem(value: type, child: Text(type.tr)),
          ],
          onChanged: (type) => _type = type,
        ),
        CustomDropdownField<int?>(
          label: 'category_singular'.tr,
          value: _categoryId,
          items: [
            DropdownMenuItem(value: null, child: Text('all_categories'.tr)),
            for (final category in _categories)
              DropdownMenuItem(value: category.id, child: Text(category.name)),
          ],
          onChanged: (id) => _categoryId = id,
        ),
        ElevatedButton(onPressed: _apply, child: Text('apply_filters'.tr)),
      ],
    );
  }
}
