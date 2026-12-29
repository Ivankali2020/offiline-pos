import 'package:abpos/controllers/unit_controller.dart';
import 'package:abpos/models/unit.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/utils/validators.dart';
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

/// All units. Opened with `{'isPicker': true}`, tapping one returns it.
class UnitPage extends StatelessWidget {
  const UnitPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<UnitController>();
    final arguments = ModalRoute.of(context)?.settings.arguments;
    final isPicker = arguments is Map && arguments['isPicker'] == true;

    return AppPage(
      title: 'units'.tr,
      search: AppSearch(
        hint: 'search_units'.tr,
        onChanged: (value) => controller.searchQuery.value = value,
      ),
      actions: [
        AppGuideButton(
          title: 'unit_guide_title'.tr,
          route: AppRoutes.unitGuide,
        ),
      ],
      onAdd: () => _edit(context, controller),
      body: Obx(
        () => AppListView(
          items: controller.filteredUnits.toList(),
          isLoading: controller.isLoading.value,
          empty: AppEmptyState(
            icon: LucideIcons.ruler,
            message: 'no_units_found'.tr,
          ),
          itemBuilder: (unit) => AppListTile(
            title: unit.name,
            onTap: isPicker
                ? () => Get.back(result: unit)
                : () => _edit(context, controller, unit),
            menu: [
              AppMenuItem.edit(() => _edit(context, controller, unit)),
              AppMenuItem.delete(
                () => confirmDelete(
                  context,
                  title: 'delete_unit'.tr,
                  name: unit.name,
                  onConfirm: () => controller.deleteUnit(unit.id!),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _edit(BuildContext context, UnitController controller, [Unit? unit]) {
    NameForm.show(
      context,
      title: unit == null ? 'add_unit'.tr : 'edit_unit'.tr,
      name: unit?.name,
      hasDescription: false,
      nameValidator: (value) =>
          requiredText(value) ??
          (controller.isNameTaken(value!, except: unit)
              ? 'name_taken'.tr
              : null),
      onSave: (name, _) {
        final now = DateTime.now().toIso8601String();
        final saved = Unit(
          id: unit?.id,
          name: name,
          createdAt: unit?.createdAt ?? now,
          updatedAt: now,
        );
        return unit == null
            ? controller.addUnit(saved)
            : controller.updateUnit(saved);
      },
    );
  }
}
