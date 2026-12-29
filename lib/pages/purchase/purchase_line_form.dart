import 'package:abpos/controllers/purchase_cart_controller.dart';
import 'package:abpos/controllers/settings_controller.dart';
import 'package:abpos/models/product_unit.dart';
import 'package:abpos/models/purchase_product.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/utils/validators.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:abpos/widgets/app_filters.dart';
import 'package:abpos/widgets/form/custom_date_field.dart';
import 'package:abpos/widgets/form/custom_text_field.dart';
import 'package:abpos/widgets/form/form_action_buttons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// The sheet for the unit, the quantity and the prices of one product in a
/// purchase.
class PurchaseLineForm extends StatefulWidget {
  const PurchaseLineForm({
    super.key,
    required this.line,
    required this.units,
    required this.isNew,
  });

  final PurchaseLine line;

  /// The units to choose from, smallest first.
  final List<ProductUnit> units;
  final bool isNew;

  /// Resolves to what was typed in, or null when cancelled.
  static Future<PurchaseLine?> show(
    BuildContext context, {
    required String title,
    required PurchaseLine line,
    required List<ProductUnit> units,
    bool isNew = false,
  }) {
    return AppBottomSheet.show<PurchaseLine>(
      context,
      title: title,
      child: PurchaseLineForm(line: line, units: units, isNew: isNew),
    );
  }

  @override
  State<PurchaseLineForm> createState() => _PurchaseLineFormState();
}

class _PurchaseLineFormState extends State<PurchaseLineForm> {
  final _formKey = GlobalKey<FormState>();
  late ProductUnit? _unit = widget.line.unit;
  late final _quantity = TextEditingController(text: '${widget.line.quantity}');
  late final _costPrice = TextEditingController(
    text: formatForInput(widget.line.costPrice),
  );
  late final _sellPrice = TextEditingController(
    text: formatForInput(widget.line.sellPrice),
  );
  late final _expiry = TextEditingController(text: widget.line.expiredDate);
  late final _batchNumber = TextEditingController(
    text: widget.line.batchNumber,
  );

  @override
  void dispose() {
    _quantity.dispose();
    _costPrice.dispose();
    _sellPrice.dispose();
    _expiry.dispose();
    _batchNumber.dispose();
    super.dispose();
  }

  /// Shows the same cost in the new unit, and the price it is sold for.
  void _selectUnit(ProductUnit unit) {
    final cost = double.tryParse(_costPrice.text.trim());
    final oldRate = _unit?.conversionRate ?? 1;
    setState(() {
      _unit = unit;
      if (cost != null) {
        _costPrice.text = formatForInput(cost / oldRate * unit.conversionRate);
      }
      _sellPrice.text = formatForInput(unit.sellingPrice);
    });
  }

  Future<void> _generateBatchNumber() async {
    final number = await Get.find<PurchaseCartController>().nextBatchNumber();
    if (mounted) _batchNumber.text = number;
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop<PurchaseLine>(context, (
      unit: _unit,
      quantity: int.parse(_quantity.text.trim()),
      costPrice: double.parse(_costPrice.text.trim()),
      sellPrice: double.parse(_sellPrice.text.trim()),
      expiredDate: textOrNull(_expiry.text),
      batchNumber: textOrNull(_batchNumber.text),
    ));
  }

  @override
  Widget build(BuildContext context) {
    const number = TextInputType.numberWithOptions(decimal: true);
    String label(String key) =>
        [key.tr, if (_unit case final unit?) '(${unit.name})'].join(' ');

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.xl,
        children: [
          if (widget.units.length > 1)
            AppChipRow(
              chips: [
                for (final unit in widget.units.reversed)
                  ChoiceChip(
                    label: Text(unit.name),
                    selected: unit.unitId == _unit?.unitId,
                    onSelected: (_) => _selectUnit(unit),
                  ),
              ],
            ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CustomTextField(
                controller: _quantity,
                label: label('quantity'),
                isRequired: true,
                keyboardType: TextInputType.number,
                validator: requiredQuantity,
              ),
              ?_buildBaseQuantity(),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.md,
            children: [
              Expanded(
                child: CustomTextField(
                  controller: _costPrice,
                  label: label('buy_price'),
                  isRequired: true,
                  keyboardType: number,
                  validator: requiredPrice,
                ),
              ),
              Expanded(
                child: CustomTextField(
                  controller: _sellPrice,
                  label: label('sell_price'),
                  isRequired: true,
                  keyboardType: number,
                  validator: requiredPrice,
                ),
              ),
            ],
          ),
          if (Get.find<SettingsController>().usesBatches) ...[
            CustomDateField(controller: _expiry, label: 'expired_date'.tr),
            _buildBatchNumber(),
          ],
          FormActionButtons(
            confirmLabel: widget.isNew ? 'add'.tr : 'save'.tr,
            onConfirm: _save,
          ),
        ],
      ),
    );
  }

  /// The button is only there while the field is empty, so that it never replaces
  /// the number on the box.
  Widget _buildBatchNumber() {
    return ValueListenableBuilder(
      valueListenable: _batchNumber,
      builder: (context, value, _) => CustomTextField(
        controller: _batchNumber,
        label: 'batch_number'.tr,
        suffixIcon: value.text.isEmpty
            ? IconButton(
                tooltip: 'generate_batch_number'.tr,
                icon: const Icon(LucideIcons.wandSparkles, size: 18),
                onPressed: _generateBatchNumber,
              )
            : IconButton(
                tooltip: 'clear'.tr,
                icon: const Icon(LucideIcons.x, size: 18),
                onPressed: _batchNumber.clear,
              ),
      ),
    );
  }

  /// `= 500 Tablet`, what is added to the stock. Follows the typed quantity.
  Widget? _buildBaseQuantity() {
    final unit = _unit;
    if (unit == null || unit.isBase) return null;

    return ListenableBuilder(
      listenable: _quantity,
      builder: (context, _) {
        final quantity = int.tryParse(_quantity.text.trim());
        if (quantity == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: AppSpace.sm),
          child: Text(
            '= ${formatNumber((quantity * unit.conversionRate).round())} '
            '${widget.units.first.name}',
            style: AppText.detail,
          ),
        );
      },
    );
  }
}
