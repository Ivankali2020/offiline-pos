import 'package:abpos/controllers/purchase_controller.dart';
import 'package:abpos/controllers/supplier_controller.dart';
import 'package:abpos/models/supplier.dart';
import 'package:abpos/pages/manage/supplier_form.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:abpos/widgets/app_list_view.dart';
import 'package:abpos/widgets/app_loading.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_record_card.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:abpos/widgets/confirm_delete.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// All suppliers, with what was bought from them and what is still to pay.
/// Tapping one shows its purchases. Opened with `{'isPicker': true}`, tapping
/// one returns it.
class SupplierPage extends StatelessWidget {
  const SupplierPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<SupplierController>();
    final arguments = ModalRoute.of(context)?.settings.arguments;
    final isPicker = arguments is Map && arguments['isPicker'] == true;

    return AppPage(
      title: 'suppliers'.tr,
      summary: Obx(
        () => AppSummary(
          _describe(controller.filteredSuppliers),
          isLoading: controller.isLoading.value,
        ),
      ),
      search: AppSearch(
        hint: 'search_suppliers'.tr,
        onChanged: (value) => controller.searchQuery.value = value,
      ),
      onAdd: () => SupplierForm.show(context),
      body: Obx(
        () => AppListView(
          items: controller.filteredSuppliers.toList(),
          isLoading: controller.isLoading.value,
          skeletonCard: const SkeletonRecord(),
          onRefresh: controller.loadSuppliers,
          empty: AppEmptyState(
            icon: LucideIcons.truck,
            message: controller.suppliers.isEmpty
                ? 'no_suppliers_yet'.tr
                : 'no_suppliers_found'.tr,
          ),
          itemBuilder: (supplier) => _SupplierCard(
            supplier: supplier,
            onTap: isPicker
                ? () => Get.back(result: supplier)
                : () => _openPurchases(supplier),
          ),
        ),
      ),
    );
  }

  /// `7 suppliers`, `Due 25,083 Ks`.
  static List<String> _describe(List<Supplier> suppliers) {
    final purchases = Get.find<PurchaseController>();
    final due = suppliers.fold(
      0.0,
      (sum, supplier) => sum + purchases.totalsOf(supplier.id).due,
    );
    return [
      formatCount('supplier', suppliers.length),
      if (due > 0) '${'due'.tr} ${formatMoney(due)}',
    ];
  }

  static Future<void> _openPurchases(Supplier supplier) async {
    final controller = Get.find<PurchaseController>();
    controller.filter.value = PurchaseFilter.all;
    controller.supplierId.value = supplier.id;
    await Get.toNamed(AppRoutes.purchases);
    controller.supplierId.value = null;
  }
}

class _SupplierCard extends StatelessWidget {
  const _SupplierCard({required this.supplier, required this.onTap});

  final Supplier supplier;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final totals = Get.find<PurchaseController>().totalsOf(supplier.id);
      final hasPurchases = totals.count > 0;

      return AppRecordCard(
        title: supplier.name,
        facts: [
          for (final (icon, text) in [
            (LucideIcons.phone, supplier.phone),
            (LucideIcons.mail, supplier.email),
            (LucideIcons.stickyNote, supplier.address),
          ])
            if (text != null && text.trim().isNotEmpty)
              AppFact(icon, text.trim()),
        ],
        details: [
          if (hasPurchases)
            AppFact(
              LucideIcons.packagePlus,
              formatCount('purchase', totals.count),
            ),
        ],
        amount: hasPurchases ? formatMoney(totals.amount) : null,
        amountDetail: totals.due > 0
            ? '${'due'.tr} ${formatMoney(totals.due)}'
            : null,
        amountDetailColor: AppColors.warning,
        onTap: onTap,
        menu: [
          AppMenuItem.edit(() => SupplierForm.show(context, supplier)),
          AppMenuItem.delete(
            () => confirmDelete(
              context,
              title: 'delete_supplier'.tr,
              name: supplier.name,
              onConfirm: () =>
                  Get.find<SupplierController>().deleteSupplier(supplier.id!),
            ),
          ),
        ],
      );
    });
  }
}
