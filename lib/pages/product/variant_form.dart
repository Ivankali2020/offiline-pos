import 'package:abpos/controllers/product_controller.dart';
import 'package:abpos/models/variant.dart';
import 'package:abpos/pages/product/attribute_fields.dart';
import 'package:abpos/pages/product/batch_section.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/utils/validators.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:abpos/widgets/form/barcode_scanner_button.dart';
import 'package:abpos/widgets/form/custom_date_field.dart';
import 'package:abpos/widgets/form/custom_text_field.dart';
import 'package:abpos/widgets/form/form_action_buttons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The sheet for one variant of the product form. Nothing is stored until the
/// product is saved.
class VariantForm extends StatefulWidget {
  const VariantForm({super.key, required this.variant, required this.drafts});

  final Variant? variant;
  final List<AttributeDraft> drafts;

  /// Resolves to the new or changed variant, or null when cancelled.
  static Future<Variant?> show(BuildContext context, [Variant? variant]) async {
    // Loaded first, because saving without them would remove them.
    final drafts = await VariantAttributes.load(variant?.attributes);
    if (!context.mounted) return null;

    return AppBottomSheet.show<Variant>(
      context,
      title: variant == null ? 'add_variant'.tr : 'edit_variant'.tr,
      child: VariantForm(variant: variant, drafts: drafts),
    );
  }

  @override
  State<VariantForm> createState() => _VariantFormState();
}

class _VariantFormState extends State<VariantForm> {
  final _formKey = GlobalKey<FormState>();

  /// Whether the stock and the expiry date are changed on the batches. A variant
  /// that is not stored yet has none.
  late final _isStockOnBatches =
      widget.variant?.id != null && Get.find<ProductController>().usesBatches;

  late final _name = TextEditingController(text: widget.variant?.name);
  late final _sku = TextEditingController(text: widget.variant?.sku);
  late final _stock = TextEditingController(
    text: '${widget.variant?.stockQuantity ?? 0}',
  );
  late final _buyPrice = TextEditingController(
    text: formatForInput(widget.variant?.buyPrice),
  );
  late final _sellPrice = TextEditingController(
    text: formatForInput(widget.variant?.sellPrice),
  );
  late final _expiry = TextEditingController(text: widget.variant?.expiredDate);

  @override
  void dispose() {
    for (final field in [_name, _sku, _stock, _buyPrice, _sellPrice, _expiry]) {
      field.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final variant = widget.variant;
    final expiry = _expiry.text.trim();
    Navigator.pop(
      context,
      Variant(
        id: variant?.id,
        productId: variant?.productId ?? 0,
        name: _name.text.trim(),
        attributes: VariantAttributes.encode(widget.drafts),
        sku: _sku.text.trim(),
        stockQuantity: int.parse(_stock.text.trim()),
        sellPrice: double.parse(_sellPrice.text.trim()),
        buyPrice: double.parse(_buyPrice.text.trim()),
        expiredDate: expiry.isEmpty ? null : expiry,
        createdAt: variant?.createdAt,
        updatedAt: variant?.updatedAt,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const number = TextInputType.numberWithOptions(decimal: true);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.lg,
        children: [
          CustomTextField(
            controller: _name,
            label: 'name'.tr,
            isRequired: true,
            validator: requiredText,
          ),
          CustomTextField(
            controller: _sku,
            label: 'sku_barcode'.tr,
            isRequired: true,
            validator: requiredText,
            suffixIcon: BarcodeScannerButton(
              onScan: (code) => _sku.text = code,
            ),
          ),
          if (_isStockOnBatches)
            StockOnBatches(
              label: 'stock'.tr,
              stock: widget.variant!.stockQuantity,
            )
          else
            CustomTextField(
              controller: _stock,
              label: 'stock'.tr,
              isRequired: true,
              keyboardType: TextInputType.number,
              validator: requiredCount,
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.md,
            children: [
              Expanded(
                child: CustomTextField(
                  controller: _buyPrice,
                  label: 'buy_price'.tr,
                  isRequired: true,
                  keyboardType: number,
                  validator: requiredPrice,
                ),
              ),
              Expanded(
                child: CustomTextField(
                  controller: _sellPrice,
                  label: 'sell_price'.tr,
                  isRequired: true,
                  keyboardType: number,
                  validator: requiredPrice,
                ),
              ),
            ],
          ),
          if (!_isStockOnBatches)
            CustomDateField(controller: _expiry, label: 'expired_date'.tr),
          AttributeFields(drafts: widget.drafts),
          FormActionButtons(
            confirmLabel: widget.variant == null ? 'add'.tr : 'save'.tr,
            onConfirm: _save,
          ),
        ],
      ),
    );
  }
}
