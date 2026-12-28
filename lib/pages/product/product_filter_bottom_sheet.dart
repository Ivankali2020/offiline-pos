import 'package:abpos/controllers/brand_controller.dart';
import 'package:abpos/controllers/category_controller.dart';
import 'package:abpos/controllers/product_controller.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:abpos/widgets/form/custom_dropdown_field.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Filters the Products tab by brand and category.
class ProductFilterBottomSheet extends StatefulWidget {
  const ProductFilterBottomSheet({super.key, required this.controller});

  final ProductController controller;

  static Future<void> show(BuildContext context, ProductController controller) {
    return AppBottomSheet.show<void>(
      context,
      title: 'filter_products'.tr,
      trailing: TextButton(
        onPressed: () {
          controller.selectedBrandId.value = null;
          controller.selectedCategoryId.value = null;
          Get.back<void>();
        },
        child: Text('reset'.tr),
      ),
      child: ProductFilterBottomSheet(controller: controller),
    );
  }

  @override
  State<ProductFilterBottomSheet> createState() =>
      _ProductFilterBottomSheetState();
}

class _ProductFilterBottomSheetState extends State<ProductFilterBottomSheet> {
  final _brands = Get.find<BrandController>().brands;
  final _categories = Get.find<CategoryController>().categories;

  // A brand or category that was deleted meanwhile is not in the list.
  late int? _brandId = _brands
      .firstWhereOrNull(
        (brand) => brand.id == widget.controller.selectedBrandId.value,
      )
      ?.id;
  late int? _categoryId = _categories
      .firstWhereOrNull(
        (category) => category.id == widget.controller.selectedCategoryId.value,
      )
      ?.id;

  void _apply() {
    widget.controller.selectedBrandId.value = _brandId;
    widget.controller.selectedCategoryId.value = _categoryId;
    Get.back<void>();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CustomDropdownField<int?>(
          label: 'brand_singular'.tr,
          value: _brandId,
          items: [
            DropdownMenuItem(value: null, child: Text('all_brands'.tr)),
            for (final brand in _brands)
              DropdownMenuItem(value: brand.id, child: Text(brand.name)),
          ],
          onChanged: (id) => _brandId = id,
        ),
        const SizedBox(height: AppSpace.lg),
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
        const SizedBox(height: AppSpace.lg),
        ElevatedButton(onPressed: _apply, child: Text('apply_filters'.tr)),
      ],
    );
  }
}
