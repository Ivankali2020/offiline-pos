import 'package:abpos/controllers/brand_controller.dart';
import 'package:abpos/models/brand.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/widgets/app_guide.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:abpos/widgets/app_list_view.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:abpos/widgets/confirm_delete.dart';
import 'package:abpos/widgets/form/name_form.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// All brands. Opened with `{'isPicker': true}`, tapping one returns it.
class BrandPage extends StatelessWidget {
  const BrandPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<BrandController>();
    final arguments = ModalRoute.of(context)?.settings.arguments;
    final isPicker = arguments is Map && arguments['isPicker'] == true;

    return AppPage(
      title: 'brands'.tr,
      search: AppSearch(
        hint: 'search_brands'.tr,
        onChanged: (value) => controller.searchQuery.value = value,
      ),
      actions: [
        AppGuideButton(
          title: 'catalog_guide_title'.tr,
          route: AppRoutes.catalogGuide,
        ),
      ],
      onAdd: () => _edit(context, controller),
      body: Obx(
        () => AppListView(
          items: controller.filteredBrands.toList(),
          isLoading: controller.isLoading.value,
          empty: AppEmptyState(
            icon: LucideIcons.tag,
            message: 'no_brands_found'.tr,
          ),
          itemBuilder: (brand) => AppListTile(
            title: brand.name,
            detail: brand.description,
            onTap: isPicker
                ? () => Get.back(result: brand)
                : () => _edit(context, controller, brand),
            menu: [
              AppMenuItem.edit(() => _edit(context, controller, brand)),
              AppMenuItem.delete(
                () => confirmDelete(
                  context,
                  title: 'delete_brand'.tr,
                  name: brand.name,
                  onConfirm: () => controller.deleteBrand(brand.id!),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _edit(BuildContext context, BrandController controller, [Brand? brand]) {
    NameForm.show(
      context,
      title: brand == null ? 'add_brand'.tr : 'edit_brand'.tr,
      name: brand?.name,
      description: brand?.description,
      onSave: (name, description) {
        final saved = Brand(
          id: brand?.id,
          sellerId: 1,
          name: name,
          description: description,
          createdAt: brand?.createdAt,
        );
        return brand == null
            ? controller.addBrand(saved)
            : controller.updateBrand(saved);
      },
    );
  }
}
