import 'package:abpos/controllers/payment_controller.dart';
import 'package:abpos/controllers/purchase_controller.dart';
import 'package:abpos/models/purchase.dart';
import 'package:abpos/models/purchase_payment.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/utils/validators.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:abpos/widgets/form/custom_date_field.dart';
import 'package:abpos/widgets/form/custom_text_field.dart';
import 'package:abpos/widgets/form/form_action_buttons.dart';
import 'package:abpos/widgets/form/payment_field.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The sheet that records a payment for a purchase. Suggests all that is due.
class PurchasePaymentForm extends StatefulWidget {
  const PurchasePaymentForm({super.key, required this.purchase});

  final Purchase purchase;

  /// Resolves to the changed purchase, or null when cancelled.
  static Future<Purchase?> show(BuildContext context, Purchase purchase) {
    return AppBottomSheet.show<Purchase>(
      context,
      title: 'record_payment'.tr,
      child: PurchasePaymentForm(purchase: purchase),
    );
  }

  @override
  State<PurchasePaymentForm> createState() => _PurchasePaymentFormState();
}

class _PurchasePaymentFormState extends State<PurchasePaymentForm> {
  final _formKey = GlobalKey<FormState>();
  late final _amount = TextEditingController(
    text: formatForInput(widget.purchase.dueAmount),
  );
  final _date = TextEditingController(text: formatDateInput(DateTime.now()));
  int? _paymentId = Get.find<PaymentController>().cash?.id;
  bool _isSaving = false;

  double get _due => widget.purchase.dueAmount;

  @override
  void dispose() {
    _amount.dispose();
    _date.dispose();
    super.dispose();
  }

  String? _validateAmount(String? value) {
    final error = requiredAmount(value);
    if (error != null) return error;
    // The amount due is shown without decimals, so allow the rounded one.
    return double.parse(value!.trim()) > _due.ceil()
        ? 'payment_above_due'.tr
        : null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      final purchase = await Get.find<PurchaseController>().addPayment(
        PurchasePayment(
          purchaseId: widget.purchase.id!,
          amount: double.parse(_amount.text.trim()),
          paymentId: _paymentId,
          createdAt: atTimeOf(_date.text, DateTime.now()).toIso8601String(),
        ),
      );
      if (mounted) Navigator.pop(context, purchase);
    } catch (error, stack) {
      debugPrint('Saving the payment failed: $error\n$stack');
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.xl,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.sm,
            children: [
              CustomTextField(
                controller: _amount,
                label: 'amount'.tr,
                isRequired: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: _validateAmount,
              ),
              ListenableBuilder(
                listenable: _amount,
                builder: (context, _) =>
                    DueText(_due - (double.tryParse(_amount.text.trim()) ?? 0)),
              ),
            ],
          ),
          PaymentField(
            paymentId: _paymentId,
            onChanged: (id) => setState(() => _paymentId = id),
          ),
          CustomDateField(
            controller: _date,
            label: 'date'.tr,
            isRequired: true,
          ),
          FormActionButtons(onConfirm: _save, isLoading: _isSaving),
        ],
      ),
    );
  }
}

/// `Due 2,680 Ks`, orange while something is left to pay.
class DueText extends StatelessWidget {
  const DueText(this.due, {super.key});

  final double due;

  @override
  Widget build(BuildContext context) {
    return Text(
      '${'due'.tr} ${formatMoney(due > 0 ? due : 0)}',
      style: AppText.detail.copyWith(color: due > 0 ? AppColors.warning : null),
    );
  }
}
