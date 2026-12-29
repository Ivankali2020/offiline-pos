import 'package:abpos/controllers/attribute_controller.dart';
import 'package:abpos/models/attribute.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/widgets/app_guide.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:abpos/widgets/app_list_view.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:abpos/widgets/confirm_delete.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// What products can be described with, for example Size and its values.
class AttributePage extends StatelessWidget {
  const AttributePage({super.key});

  void _edit([Attribute? attribute]) =>
      Get.toNamed(AppRoutes.attributeForm, arguments: attribute);

  Future<void> _delete(
    BuildContext context,
    AttributeController controller,
    Attribute attribute,
  ) async {
    final name = attribute.name.trim();
    if (await controller.isAttributeUsed(attribute.id!)) {
      showInUseError(name);
    } else if (context.mounted) {
      await confirmDelete(
        context,
        title: 'delete_attribute'.tr,
        name: name,
        onConfirm: () => controller.deleteAttribute(attribute.id!),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AttributeController>();

    return AppPage(
      title: 'attributes'.tr,
      search: AppSearch(
        hint: 'search_attributes'.tr,
        onChanged: (value) => controller.searchQuery.value = value,
      ),
      actions: [
        AppGuideButton(
          title: 'attribute_guide_title'.tr,
          route: AppRoutes.attributeGuide,
        ),
      ],
      onAdd: _edit,
      body: Obx(
        () => AppListView(
          items: controller.filteredAttributes.toList(),
          isLoading: controller.isLoading.value,
          onRefresh: controller.loadAttributes,
          empty: AppEmptyState(
            icon: LucideIcons.listTree,
            message: controller.attributes.isEmpty
                ? 'no_attributes_found'.tr
                : 'no_attributes_match'.tr,
          ),
          itemBuilder: (attribute) => AppListTile(
            title: attribute.name.trim(),
            detail: controller
                .valuesOf(attribute)
                .map((value) => value.value.trim())
                .join(', '),
            badge: attribute.isColor ? AppBadge('color'.tr) : null,
            onTap: () => _edit(attribute),
            menu: [
              AppMenuItem.edit(() => _edit(attribute)),
              AppMenuItem.delete(() => _delete(context, controller, attribute)),
            ],
          ),
        ),
      ),
    );
  }
}
