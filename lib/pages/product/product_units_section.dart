import 'package:abpos/data/repositories/product_unit_repository.dart';
import 'package:abpos/models/product_unit.dart';
import 'package:abpos/models/unit.dart';
import 'package:abpos/pages/product/product_unit_form.dart';
import 'package:abpos/pages/product/product_unit_row.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:abpos/widgets/form/add_button.dart';
import 'package:abpos/widgets/form/custom_nav_selector.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// What a product is counted and sold in, inside the product form.
class ProductUnitsSection extends StatelessWidget {
  const ProductUnitsSection({
    super.key,
    required this.baseUnit,
    required this.units,
    required this.block,
    required this.mustRecount,
    required this.onBaseUnitChanged,
    required this.onUnitsChanged,
  });

  final Unit? baseUnit;

  /// The units bigger than [baseUnit].
  final List<ProductUnit> units;

  /// Why [baseUnit] cannot be changed, or null when it can.
  final BaseUnitBlock? block;

  /// Whether the stock and the prices were typed in for another unit.
  final bool mustRecount;
  final ValueChanged<Unit?> onBaseUnitChanged;
  final ValueChanged<List<ProductUnit>> onUnitsChanged;

  Future<void> _pickBaseUnit() async {
    if (block case final block?) {
      Get.snackbar('error'.tr, switch (block) {
        BaseUnitBlock.used => 'base_unit_used'.tr,
        BaseUnitBlock.waitingPurchase => 'base_unit_waiting'.tr,
      });
      return;
    }

    final result = await Get.toNamed(
      AppRoutes.units,
      arguments: {'isPicker': true},
    );
    if (result is! Unit) return;
    if (units.any((unit) => unit.unitId == result.id)) {
      Get.snackbar('error'.tr, 'unit_already_added'.tr);
      return;
    }
    onBaseUnitChanged(result);
  }

  Future<void> _edit(
    BuildContext context,
    Unit baseUnit, [
    ProductUnit? unit,
  ]) async {
    final others = units.where((other) => other != unit);
    final result = await ProductUnitForm.show(
      context,
      unit: unit,
      baseName: baseUnit.name,
      usedUnitIds: {baseUnit.id!, for (final other in others) other.unitId},
    );
    if (result == null) return;
    onUnitsChanged(
      [...others, result]
        ..sort((a, b) => a.conversionRate.compareTo(b.conversionRate)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final baseUnit = this.baseUnit;

    return AppSection(
      title: 'units'.tr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: CustomNavSelector(
                  label: 'base_unit'.tr,
                  value: baseUnit?.name ?? '',
                  onTap: _pickBaseUnit,
                ),
              ),
              if (baseUnit != null && units.isEmpty && block == null)
                IconButton(
                  tooltip: 'remove'.tr,
                  icon: const Icon(LucideIcons.x, size: 18),
                  onPressed: () => onBaseUnitChanged(null),
                ),
            ],
          ),
          if (baseUnit != null) ...[
            if (mustRecount)
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.md),
                child: Text(
                  'recount_note'.trParams({'unit': baseUnit.name}),
                  style: AppText.detail.copyWith(color: AppColors.warning),
                ),
              ),
            const SizedBox(height: AppSpace.sm),
            for (final unit in units) ...[
              ProductUnitRow(
                unit: unit,
                baseName: baseUnit.name,
                onTap: () => _edit(context, baseUnit, unit),
                menu: [
                  AppMenuItem.edit(() => _edit(context, baseUnit, unit)),
                  AppMenuItem.delete(
                    () => onUnitsChanged([
                      for (final other in units)
                        if (other != unit) other,
                    ]),
                  ),
                ],
              ),
              const Divider(),
            ],
            AddButton(
              label: 'add_unit'.tr,
              onPressed: () => _edit(context, baseUnit),
            ),
          ],
        ],
      ),
    );
  }
}
