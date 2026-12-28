import 'package:abpos/models/product_unit.dart';
import 'package:abpos/models/unit.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/utils/validators.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:abpos/widgets/form/barcode_scanner_button.dart';
import 'package:abpos/widgets/form/custom_nav_selector.dart';
import 'package:abpos/widgets/form/custom_text_field.dart';
import 'package:abpos/widgets/form/form_action_buttons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The sheet for one unit bigger than the base unit. Nothing is stored until
/// the product is saved.
class ProductUnitForm extends StatefulWidget {
  const ProductUnitForm({
    super.key,
    required this.unit,
    required this.baseName,
    required this.usedUnitIds,
  });

  final ProductUnit? unit;
  final String baseName;

  /// The base unit and the other units of the product.
  final Set<int> usedUnitIds;

  /// Resolves to the new or changed unit, or null when cancelled.
  static Future<ProductUnit?> show(
    BuildContext context, {
    ProductUnit? unit,
    required String baseName,
    required Set<int> usedUnitIds,
  }) {
    return AppBottomSheet.show<ProductUnit>(
      context,
      title: unit == null ? 'add_unit'.tr : 'edit_unit'.tr,
      child: ProductUnitForm(
        unit: unit,
        baseName: baseName,
        usedUnitIds: usedUnitIds,
      ),
    );
  }

  @override
  State<ProductUnitForm> createState() => _ProductUnitFormState();
}

class _ProductUnitFormState extends State<ProductUnitForm> {
  static const _number = TextInputType.numberWithOptions(decimal: true);

  final _formKey = GlobalKey<FormState>();
  late int? _unitId = widget.unit?.unitId;
  late String _unitName = widget.unit?.name ?? '';
  late final _rate = TextEditingController(
    text: widget.unit == null
        ? ''
        : formatForInput(widget.unit!.conversionRate),
  );
  late final _price = TextEditingController(
    text: widget.unit == null ? '' : formatForInput(widget.unit!.sellingPrice),
  );
  late final _barcode = TextEditingController(text: widget.unit?.barcode);

  @override
  void dispose() {
    _rate.dispose();
    _price.dispose();
    _barcode.dispose();
    super.dispose();
  }

  Future<void> _pickUnit() async {
    final result = await Get.toNamed(
      AppRoutes.units,
      arguments: {'isPicker': true},
    );
    if (result is! Unit || !mounted) return;
    setState(() {
      _unitId = result.id;
      _unitName = result.name;
    });
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final unit = widget.unit;
    Navigator.pop(
      context,
      ProductUnit(
        id: unit?.id,
        productId: unit?.productId ?? 0,
        unitId: _unitId!,
        unitName: _unitName,
        conversionRate: double.parse(_rate.text.trim()),
        sellingPrice: double.parse(_price.text.trim()),
        barcode: textOrNull(_barcode.text),
        createdAt: unit?.createdAt,
        updatedAt: unit?.updatedAt,
      ),
    );
  }

  String? _validateUnit() {
    if (_unitId == null) return 'required_field'.tr;
    return widget.usedUnitIds.contains(_unitId)
        ? 'unit_already_added'.tr
        : null;
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteractionIfError,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.lg,
        children: [
          CustomNavSelector(
            // A new choice starts without the old error.
            key: ValueKey(_unitId),
            label: 'unit_singular'.tr,
            value: _unitName,
            isRequired: true,
            validator: (_) => _validateUnit(),
            onTap: _pickUnit,
          ),
          CustomTextField(
            controller: _rate,
            label: 'unit_rate'.trParams({
              'unit': _unitName.isEmpty ? 'unit_singular'.tr : _unitName,
              'base': widget.baseName,
            }),
            isRequired: true,
            keyboardType: TextInputType.number,
            validator: requiredConversionRate,
          ),
          CustomTextField(
            controller: _price,
            label: 'sell_price'.tr,
            isRequired: true,
            keyboardType: _number,
            validator: requiredPrice,
          ),
          CustomTextField(
            controller: _barcode,
            label: 'barcode'.tr,
            suffixIcon: BarcodeScannerButton(
              onScan: (code) => _barcode.text = code,
            ),
          ),
          FormActionButtons(
            confirmLabel: widget.unit == null ? 'add'.tr : 'save'.tr,
            onConfirm: _save,
          ),
        ],
      ),
    );
  }
}
