import 'package:abpos/controllers/purchase_controller.dart';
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
      summary: Obx(() => AppSummary(_describe(controller.filteredPurchases))),
      search: AppSearch(
        hint: 'search_purchases'.tr,
        onChanged: (value) => controller.searchQuery.value = value,
      ),
      onAdd: () => Get.toNamed(AppRoutes.purchaseCreate),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Obx(() => _buildStatusChips(controller)),
          Expanded(
            child: Obx(
              () => AppDateList(
                items: controller.filteredPurchases,
                dateOf: (purchase) => purchase.createdAt,
                describe: _describe,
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
}

/// `2 purchases`, `90,000 Ks`.
List<String> _describe(List<Purchase> purchases) => [
  formatCount('purchase', purchases.length),
  formatMoney(purchases.fold(0.0, (sum, item) => sum + item.totalAmount)),
];
