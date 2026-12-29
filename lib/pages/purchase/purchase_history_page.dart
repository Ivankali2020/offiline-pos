import 'package:abpos/controllers/purchase_controller.dart';
import 'package:abpos/controllers/supplier_controller.dart';
import 'package:abpos/models/purchase.dart';
import 'package:abpos/pages/purchase/purchase_card.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_date_list.dart';
import 'package:abpos/widgets/app_filters.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class PurchaseHistoryPage extends StatelessWidget {
  const PurchaseHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<PurchaseController>();

    return AppPage(
      title: 'purchases'.tr,
      summary: Obx(
        () => AppSummary(
          _describe(controller, controller.filteredPurchases),
          isLoading: controller.isLoading.value,
        ),
      ),
      search: AppSearch(
        hint: 'search_purchases'.tr,
        onChanged: (value) => controller.searchQuery.value = value,
      ),
      onAdd: () => Get.toNamed(AppRoutes.purchaseCreate),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Obx(() => _buildStatusChips(controller)),
          Obx(() => _buildSupplierFilter(controller)),
          Expanded(
            child: Obx(
              () => AppDateList(
                items: controller.filteredPurchases,
                isLoading: controller.isLoading.value,
                dateOf: (purchase) => purchase.createdAt,
                describe: (purchases) => _describe(controller, purchases),
                byMonth: true,
                onRefresh: controller.loadPurchases,
                empty: AppEmptyState(
                  icon: LucideIcons.packagePlus,
                  message: controller.purchases.isEmpty
                      ? 'no_purchases_yet'.tr
                      : 'no_matching_purchases'.tr,
                ),
                itemBuilder: (purchase) => PurchaseCard(purchase: purchase),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChips(PurchaseController controller) {
    return AppChipRow(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.lg,
        AppSpace.sm,
        AppSpace.lg,
        0,
      ),
      chips: [
        for (final filter in PurchaseFilter.values)
          ChoiceChip(
            label: Text(
              '${filter.label} · ${formatNumber(controller.count(filter))}',
            ),
            selected: controller.filter.value == filter,
            onSelected: (_) => controller.filter.value = filter,
          ),
      ],
    );
  }

  Widget _buildSupplierFilter(PurchaseController controller) {
    final id = controller.supplierId.value;
    final supplier = Get.find<SupplierController>().suppliers.firstWhereOrNull(
      (supplier) => supplier.id == id,
    );

    return AppActiveFilters(
      filters: {
        if (id != null)
          '${'supplier_singular'.tr}: ${supplier?.name ?? '-'}': () =>
              controller.supplierId.value = null,
      },
    );
  }

  /// `2 purchases`, `90,000 Ks`. For unpaid purchases the amount is what is
  /// still due.
  static List<String> _describe(
    PurchaseController controller,
    List<Purchase> purchases,
  ) {
    final isUnpaid = controller.filter.value == PurchaseFilter.unpaid;
    final amount = formatMoney(
      purchases.fold(
        0.0,
        (sum, item) => sum + (isUnpaid ? item.dueAmount : item.totalAmount),
      ),
    );
    return [
      formatCount('purchase', purchases.length),
      isUnpaid ? '${'due'.tr} $amount' : amount,
    ];
  }
}
