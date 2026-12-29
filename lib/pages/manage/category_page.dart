import 'package:abpos/controllers/category_controller.dart';
import 'package:abpos/controllers/product_controller.dart';
import 'package:abpos/models/category.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/utils/formatters.dart';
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

/// All categories. Opened with `{'isPicker': true}`, tapping one returns it.
class CategoryPage extends StatelessWidget {
  const CategoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<CategoryController>();
    final arguments = ModalRoute.of(context)?.settings.arguments;
    final isPicker = arguments is Map && arguments['isPicker'] == true;

    return AppPage(
      title: 'categories'.tr,
      search: AppSearch(
        hint: 'search_categories'.tr,
        onChanged: (value) => controller.searchQuery.value = value,
      ),
      actions: [
        AppGuideButton(
          title: 'catalog_guide_title'.tr,
          route: AppRoutes.catalogGuide,
        ),
      ],
      onAdd: () => _edit(context, controller),
      body: Obx(() {
        final productCounts = <int, int>{};
        for (final product in Get.find<ProductController>().products) {
          final id = product.categoryId;
          if (id != null) productCounts[id] = (productCounts[id] ?? 0) + 1;
        }

        return AppListView(
          items: controller.filteredCategories.toList(),
          isLoading: controller.isLoading.value,
          onRefresh: controller.loadCategories,
          empty: AppEmptyState(
            icon: LucideIcons.layers,
            message: 'no_categories_found'.tr,
          ),
          itemBuilder: (category) => AppListTile(
            title: category.name.trim(),
            detail: [
              formatCount('product', productCounts[category.id] ?? 0),
              category.description?.trim() ?? '',
            ].where((text) => text.isNotEmpty).join(' · '),
            onTap: isPicker
                ? () => Get.back(result: category)
                : () => _edit(context, controller, category),
            menu: [
              AppMenuItem.edit(() => _edit(context, controller, category)),
              AppMenuItem.delete(
                () => confirmDelete(
                  context,
                  title: 'delete_category'.tr,
                  name: category.name.trim(),
                  onConfirm: () => controller.deleteCategory(category.id!),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  void _edit(
    BuildContext context,
    CategoryController controller, [
    Category? old,
  ]) {
    NameForm.show(
      context,
      title: old == null ? 'add_category'.tr : 'edit_category'.tr,
      name: old?.name.trim(),
      description: old?.description,
      onSave: (name, description) {
        final now = DateTime.now().toIso8601String();
        final category = Category(
          id: old?.id,
          sellerId: old?.sellerId ?? 1,
          parentId: old?.parentId,
          name: name,
          description: description,
          isSubCategory: old?.isSubCategory ?? false,
          createdAt: old == null ? now : old.createdAt,
          updatedAt: now,
        );
        return old == null
            ? controller.addCategory(category)
            : controller.updateCategory(category);
      },
    );
  }
}
