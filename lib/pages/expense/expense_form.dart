import 'package:abpos/controllers/expense_category_controller.dart';
import 'package:abpos/controllers/expense_controller.dart';
import 'package:abpos/controllers/payment_controller.dart';
import 'package:abpos/models/expense.dart';
import 'package:abpos/models/expense_category.dart';
import 'package:abpos/models/payment.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/utils/validators.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:abpos/widgets/form/custom_date_field.dart';
import 'package:abpos/widgets/form/custom_dropdown_field.dart';
import 'package:abpos/widgets/form/custom_nav_selector.dart';
import 'package:abpos/widgets/form/custom_text_field.dart';
import 'package:abpos/widgets/form/form_action_buttons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The sheet that adds an expense, or edits [expense].
class ExpenseForm extends StatefulWidget {
  const ExpenseForm({super.key, this.expense});

  final Expense? expense;

  static Future<void> show(BuildContext context, [Expense? expense]) {
    return AppBottomSheet.show<void>(
      context,
      title: expense == null ? 'add_expense'.tr : 'edit_expense'.tr,
      child: ExpenseForm(expense: expense),
    );
  }

  @override
  State<ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends State<ExpenseForm> {
  final _formKey = GlobalKey<FormState>();
  final _categories = Get.find<ExpenseCategoryController>().categories;

  late final Expense? _old = widget.expense;

  /// Kept when only the day is changed.
  late final _time = DateTime.tryParse(_old?.createdAt ?? '') ?? DateTime.now();
  late final _amount = TextEditingController(
    text: _old == null ? '' : formatForInput(_old.amount),
  );
  late final _description = TextEditingController(text: _old?.description);
  late final _date = TextEditingController(text: formatDateInput(_time));

  late int? _categoryId = _old?.categoryId;
  late String _type = _old?.transactionType ?? Expense.types.first;
  late final List<String> _paymentMethods = _findPaymentMethods();
  late String _paymentMethod = _paymentMethods.firstWhere(
    _isOldPaymentMethod,
    orElse: () => _paymentMethods.first,
  );
  bool _isSaving = false;

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    _date.dispose();
    super.dispose();
  }

  bool _isOldPaymentMethod(String name) =>
      Payment.labelOf(name).toLowerCase() == _old?.paymentLabel.toLowerCase();

  /// The names of the payment methods in use, and the one of the old expense.
  List<String> _findPaymentMethods() {
    final names = {
      for (final payment in Get.find<PaymentController>().publishedPayments)
        payment.name,
    };
    final old = _old?.paymentMethod.trim() ?? '';
    if (old.isNotEmpty && !names.any(_isOldPaymentMethod)) names.add(old);
    return names.isEmpty ? ['Cash'] : names.toList();
  }

  Future<void> _pickCategory() async {
    final result = await Get.toNamed(
      AppRoutes.expenseCategories,
      arguments: {'isPicker': true},
    );
    if (result is ExpenseCategory && mounted) {
      setState(() => _categoryId = result.id);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final controller = Get.find<ExpenseController>();
    final expense = Expense(
      id: _old?.id,
      categoryId: _categoryId!,
      amount: double.parse(_amount.text.trim()),
      description: textOrNull(_description.text),
      paymentMethod: _paymentMethod,
      transactionType: _type,
      createdAt: atTimeOf(_date.text, _time).toIso8601String(),
      updatedAt: DateTime.now().toIso8601String(),
    );
    try {
      await (_old == null
          ? controller.addExpense(expense)
          : controller.updateExpense(expense));
      if (mounted) Navigator.pop(context);
    } catch (error, stack) {
      debugPrint('Saving the expense failed: $error\n$stack');
      Get.snackbar('error'.tr, 'save_failed'.tr);
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteractionIfError,
      child: Column(
        spacing: AppSpace.xl,
        children: [
          CustomTextField(
            controller: _amount,
            label: 'amount'.tr,
            isRequired: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: requiredAmount,
          ),
          Obx(() {
            final category = _categories.firstWhereOrNull(
              (category) => category.id == _categoryId,
            );
            return CustomNavSelector(
              // Another category starts without the error of an empty one.
              key: ValueKey(category?.id),
              label: 'category_singular'.tr,
              value: category?.name ?? '',
              isRequired: true,
              validator: requiredText,
              onTap: _pickCategory,
            );
          }),
          CustomDropdownField<String>(
            label: 'transaction_type'.tr,
            value: _type,
            items: [
              for (final type in Expense.types)
                DropdownMenuItem(value: type, child: Text(type.tr)),
            ],
            onChanged: (type) => _type = type ?? _type,
          ),
          CustomDropdownField<String>(
            label: 'payment_method'.tr,
            value: _paymentMethod,
            items: [
              for (final name in _paymentMethods)
                DropdownMenuItem(
                  value: name,
                  child: Text(Payment.labelOf(name)),
                ),
            ],
            onChanged: (name) => _paymentMethod = name ?? _paymentMethod,
          ),
          CustomDateField(
            controller: _date,
            label: 'date'.tr,
            isRequired: true,
          ),
          CustomTextField(
            controller: _description,
            label: 'description'.tr,
            maxLines: 2,
          ),
          FormActionButtons(onConfirm: _save, isLoading: _isSaving),
        ],
      ),
    );
  }
}
