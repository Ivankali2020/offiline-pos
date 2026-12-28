import 'package:abpos/controllers/supplier_controller.dart';
import 'package:abpos/models/supplier.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/widgets/form/custom_nav_selector.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// An optional supplier, chosen on the Suppliers page.
class SupplierField extends StatelessWidget {
  const SupplierField({
    super.key,
    required this.supplierId,
    required this.onChanged,
  });

  final int? supplierId;
  final ValueChanged<int?> onChanged;

  Future<void> _pick() async {
    final result = await Get.toNamed(
      AppRoutes.suppliers,
      arguments: {'isPicker': true},
    );
    if (result is Supplier) onChanged(result.id);
  }

  @override
  Widget build(BuildContext context) {
    final supplier = Get.find<SupplierController>().suppliers.firstWhereOrNull(
      (supplier) => supplier.id == supplierId,
    );

    return Row(
      children: [
        Expanded(
          child: CustomNavSelector(
            label: 'supplier_singular'.tr,
            value: supplier?.name ?? '',
            onTap: _pick,
          ),
        ),
        if (supplierId != null)
          IconButton(
            tooltip: 'remove'.tr,
            icon: const Icon(LucideIcons.x, size: 18),
            onPressed: () => onChanged(null),
          ),
      ],
    );
  }
}
