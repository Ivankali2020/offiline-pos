import 'package:abpos/controllers/product_controller.dart';
import 'package:abpos/models/product.dart';
import 'package:abpos/models/product_batch.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/utils/validators.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:abpos/widgets/form/custom_date_field.dart';
import 'package:abpos/widgets/form/custom_dropdown_field.dart';
import 'package:abpos/widgets/form/custom_text_field.dart';
import 'package:abpos/widgets/form/form_action_buttons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The sheet that adds a batch to a product, or corrects one. A new batch gets
/// the prices the product has now.
class BatchForm extends StatefulWidget {
  const BatchForm({super.key, required this.product, this.batch});

  final Product product;
  final ProductBatch? batch;

  static Future<void> show(
    BuildContext context,
    Product product, [
    ProductBatch? batch,
  ]) {
    return AppBottomSheet.show<void>(
      context,
      title: batch == null ? 'add_batch'.tr : 'edit_batch'.tr,
      child: BatchForm(product: product, batch: batch),
    );
  }

  @override
  State<BatchForm> createState() => _BatchFormState();
}

class _BatchFormState extends State<BatchForm> {
  final _formKey = GlobalKey<FormState>();
  final _controller = Get.find<ProductController>();

  late final _quantity = TextEditingController(
    text: widget.batch?.quantityLeft.toString(),
  );
  late final _expiry = TextEditingController(text: widget.batch?.expiredDate);
  late final _number = TextEditingController(text: widget.batch?.batchNumber);
  int? _variantId;
  bool _isSaving = false;

  @override
  void dispose() {
    _quantity.dispose();
    _expiry.dispose();
    _number.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      await _store();
      if (mounted) Navigator.pop(context);
    } catch (error, stack) {
      debugPrint('Saving the batch failed: $error\n$stack');
      Get.snackbar('error'.tr, 'save_failed'.tr);
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _store() {
    final batch = widget.batch;
    final quantity = int.parse(_quantity.text.trim());
    final expiredDate = textOrNull(_expiry.text);
    final batchNumber = textOrNull(_number.text);
    if (batch == null) {
      return _controller.addBatch(
        (productId: widget.product.id!, variantId: _variantId),
        quantity: quantity,
        expiredDate: expiredDate,
        batchNumber: batchNumber,
      );
    }
    return _controller.updateBatch(
      batch,
      quantityLeft: quantity,
      expiredDate: expiredDate,
      batchNumber: batchNumber,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.batch == null;
    final unit = widget.product.stockUnit;
    final label = isNew ? 'quantity'.tr : 'stock'.tr;

    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteractionIfError,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.lg,
        children: [
          if (isNew && widget.product.hasVariant)
            CustomDropdownField<int>(
              label: 'variant_singular'.tr,
              isRequired: true,
              items: [
                for (final variant in _controller.variantsOf(widget.product.id))
                  DropdownMenuItem(
                    value: variant.id,
                    child: Text(textOr(variant.name, variant.sku ?? '-')),
                  ),
              ],
              validator: (id) => id == null ? 'required_field'.tr : null,
              onChanged: (id) => _variantId = id,
            ),
          CustomTextField(
            controller: _quantity,
            label: unit == null ? label : '$label ($unit)',
            isRequired: true,
            keyboardType: TextInputType.number,
            validator: isNew ? requiredQuantity : requiredCount,
          ),
          CustomDateField(controller: _expiry, label: 'expired_date'.tr),
          CustomTextField(controller: _number, label: 'batch_number'.tr),
          FormActionButtons(
            confirmLabel: isNew ? 'add'.tr : 'save'.tr,
            onConfirm: _save,
            isLoading: _isSaving,
          ),
        ],
      ),
    );
  }
}
