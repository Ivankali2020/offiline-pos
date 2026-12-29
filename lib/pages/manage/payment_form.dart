import 'package:abpos/controllers/payment_controller.dart';
import 'package:abpos/models/payment.dart';
import 'package:abpos/models/payment_account.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/validators.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:abpos/widgets/form/custom_text_field.dart';
import 'package:abpos/widgets/form/form_action_buttons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Sheet to add or edit a way to pay, for example KBZ Pay.
class PaymentForm extends StatefulWidget {
  const PaymentForm({super.key, this.payment});

  final Payment? payment;

  static Future<void> show(BuildContext context, {Payment? payment}) {
    return AppBottomSheet.show<void>(
      context,
      title: payment == null ? 'add_payment'.tr : 'edit_payment'.tr,
      child: PaymentForm(payment: payment),
    );
  }

  @override
  State<PaymentForm> createState() => _PaymentFormState();
}

class _PaymentFormState extends State<PaymentForm> {
  final _formKey = GlobalKey<FormState>();
  late final _old = widget.payment;
  late final _name = TextEditingController(text: _old?.name);
  late final _note = TextEditingController(text: _old?.note);
  late bool _isPublished = _old?.isPublished ?? true;
  bool _isSaving = false;

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  /// Expenses store only the name, so no other method can be called Cash.
  static String? _validateName(String? value) =>
      requiredText(value) ??
      (Payment.isCashName(value!) ? 'name_taken'.tr : null);

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final controller = Get.find<PaymentController>();
    final now = DateTime.now().toIso8601String();
    final payment = Payment(
      id: _old?.id,
      name: _name.text.trim(),
      note: textOrNull(_note.text),
      isPublished: _isPublished,
      createdAt: _old == null ? now : _old.createdAt,
      updatedAt: now,
    );
    try {
      await (_old == null
          ? controller.addPayment(payment)
          : controller.updatePayment(payment));
      if (mounted) Navigator.pop(context);
    } catch (error, stack) {
      debugPrint('Saving the payment method failed: $error\n$stack');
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
            controller: _name,
            label: 'name'.tr,
            isRequired: true,
            validator: _validateName,
          ),
          CustomTextField(controller: _note, label: 'note'.tr, maxLines: 2),
          SwitchListTile(
            value: _isPublished,
            onChanged: (value) => setState(() => _isPublished = value),
            contentPadding: EdgeInsets.zero,
            title: Text('published_in_checkout'.tr, style: AppText.body),
          ),
          FormActionButtons(onConfirm: _save, isLoading: _isSaving),
        ],
      ),
    );
  }
}

/// Sheet to add or edit an account of [payment].
class PaymentAccountForm extends StatefulWidget {
  const PaymentAccountForm({super.key, required this.payment, this.account});

  final Payment payment;
  final PaymentAccount? account;

  static Future<void> show(
    BuildContext context, {
    required Payment payment,
    PaymentAccount? account,
  }) {
    final title = account == null ? 'add_account'.tr : 'edit_account'.tr;
    return AppBottomSheet.show<void>(
      context,
      title: '$title · ${payment.label}',
      child: PaymentAccountForm(payment: payment, account: account),
    );
  }

  @override
  State<PaymentAccountForm> createState() => _PaymentAccountFormState();
}

class _PaymentAccountFormState extends State<PaymentAccountForm> {
  final _formKey = GlobalKey<FormState>();
  late final _old = widget.account;
  late final _name = TextEditingController(text: _old?.name);
  late final _number = TextEditingController(text: _old?.number);
  bool _isSaving = false;

  @override
  void dispose() {
    _name.dispose();
    _number.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final controller = Get.find<PaymentController>();
    final now = DateTime.now().toIso8601String();
    final account = PaymentAccount(
      id: _old?.id,
      paymentId: widget.payment.id!,
      name: _name.text.trim(),
      number: _number.text.trim(),
      createdAt: _old == null ? now : _old.createdAt,
      updatedAt: now,
    );
    try {
      await (_old == null
          ? controller.addAccount(account)
          : controller.updateAccount(account));
      if (mounted) Navigator.pop(context);
    } catch (error, stack) {
      debugPrint('Saving the account failed: $error\n$stack');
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
            controller: _name,
            label: 'account_name'.tr,
            isRequired: true,
            validator: requiredText,
          ),
          CustomTextField(
            controller: _number,
            label: 'account_number'.tr,
            isRequired: true,
            keyboardType: TextInputType.phone,
            validator: requiredText,
          ),
          FormActionButtons(onConfirm: _save, isLoading: _isSaving),
        ],
      ),
    );
  }
}
