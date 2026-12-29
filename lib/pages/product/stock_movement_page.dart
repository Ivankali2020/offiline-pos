import 'package:abpos/controllers/product_controller.dart';
import 'package:abpos/controllers/purchase_controller.dart';
import 'package:abpos/controllers/stock_movement_controller.dart';
import 'package:abpos/models/product.dart';
import 'package:abpos/models/product_unit.dart';
import 'package:abpos/models/stock_movement.dart';
import 'package:abpos/pages/order/order_detail_page.dart';
import 'package:abpos/pages/purchase/purchase_detail_page.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_date_list.dart';
import 'package:abpos/widgets/app_filters.dart';
import 'package:abpos/widgets/app_loading.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Every change of the stock of one product, and why. Needs the [Product] as
/// route argument.
class StockMovementPage extends StatefulWidget {
  const StockMovementPage({super.key});

  @override
  State<StockMovementPage> createState() => _StockMovementPageState();
}

class _StockMovementPageState extends State<StockMovementPage> {
  static const _chipPadding = EdgeInsets.symmetric(horizontal: AppSpace.lg);

  final _products = Get.find<ProductController>();
  final _product = Get.arguments as Product;
  late final _controller = Get.put(StockMovementController(_product.id!));
  late final _units = _products.unitsOf(_product);

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'stock_movement'.tr,
      summary: Obx(_buildSummary),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpace.sm),
          Obx(
            () => AppDateChips(
              range: _controller.dateRange,
              onChanged: _controller.showRange,
              hasAll: true,
              padding: _chipPadding,
            ),
          ),
          Obx(_buildGroupChips),
          if (_product.hasVariant) Obx(_buildVariantChips),
          Expanded(child: Obx(_buildList)),
        ],
      ),
    );
  }

  Widget _buildSummary() {
    final totals = _controller.totals.value;
    final days = totals?.values ?? const [];
    final stockIn = days.fold(0, (sum, day) => sum + day.stockIn);
    final stockOut = days.fold(0, (sum, day) => sum + day.stockOut);

    return AppSummary([
      '${'stock_in'.tr} ${formatStock(stockIn, _units)}',
      '${'stock_out'.tr} ${formatStock(stockOut, _units)}',
    ], isLoading: totals == null);
  }

  Widget _buildGroupChips() {
    return AppChipRow(
      padding: _chipPadding,
      chips: [
        for (final group in StockMovementGroup.values)
          ChoiceChip(
            label: Text(group.label),
            selected: _controller.group == group,
            onSelected: (_) => _controller.showGroup(group),
          ),
      ],
    );
  }

  Widget _buildVariantChips() {
    return AppChipRow(
      padding: _chipPadding,
      chips: [
        ChoiceChip(
          label: Text('all'.tr),
          selected: _controller.variantId == null,
          onSelected: (_) => _controller.showVariant(null),
        ),
        for (final variant in _products.variantsOf(_product.id))
          ChoiceChip(
            label: Text(textOr(variant.name, variant.sku ?? '-')),
            selected: _controller.variantId == variant.id,
            onSelected: (_) => _controller.showVariant(variant.id),
          ),
      ],
    );
  }

  Widget _buildList() {
    return AppDateList(
      // Another filter starts at the top again.
      key: ValueKey(_controller.shownFilter.value),
      items: _controller.items.toList(),
      isLoading: _controller.isLoading.value,
      skeletonCard: const SkeletonTile(),
      hasMore: _controller.hasMore,
      onLoadMore: _controller.loadMore,
      dateOf: (movement) => movement.createdAt,
      describe: (_) => const [],
      onRefresh: _controller.reload,
      empty: AppEmptyState(
        icon: LucideIcons.arrowDownUp,
        message: 'no_stock_movements'.tr,
      ),
      itemBuilder: (movement) =>
          _MovementCard(movement: movement, units: _units),
    );
  }
}

class _MovementCard extends StatelessWidget {
  const _MovementCard({required this.movement, required this.units});

  final StockMovement movement;
  final List<ProductUnit> units;

  VoidCallback? get _onTap {
    final StockMovement(:orderId, :purchaseId) = movement;
    if (orderId != null) return () => OrderDetailPage.open(orderId);
    if (purchaseId != null) return () => _openPurchase(purchaseId);
    return null;
  }

  void _openPurchase(int id) {
    final purchase = Get.find<PurchaseController>().purchases.firstWhereOrNull(
      (purchase) => purchase.id == id,
    );
    if (purchase == null) return;
    Get.to(() => PurchaseDetailPage(purchase: purchase));
  }

  @override
  Widget build(BuildContext context) {
    final time = DateTime.tryParse(movement.createdAt);
    final expiry = DateTime.tryParse(movement.expiredDate ?? '');
    final variant = movement.variantName?.trim() ?? '';
    final details = [
      if (variant.isNotEmpty) variant,
      if (expiry != null) 'expires_on'.trParams({'date': formatDate(expiry)}),
    ];
    final isIn = movement.quantity > 0;

    return AppCard(
      onTap: _onTap,
      padding: const EdgeInsets.all(AppSpace.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  'movement_${movement.type.value}'.tr,
                  style: AppText.strong,
                ),
                Text(
                  [
                    if (time != null) formatTime(time),
                    ?movement.invoiceNumber,
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.detail,
                ),
                if (details.isNotEmpty)
                  Text(details.join(' · '), style: AppText.detail),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.md),
          // Many units, `12 Box, 9 Strip, 9 Tablet`, take a second line.
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 136),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 4,
              children: [
                Text(
                  '${isIn ? '+' : ''}${formatStock(movement.quantity, units)}',
                  textAlign: TextAlign.end,
                  style: AppText.strong.copyWith(
                    color: isIn ? AppColors.success : AppColors.danger,
                  ),
                ),
                Text(
                  'stock_left'.trParams({
                    'qty': formatStock(movement.stockAfter, units),
                  }),
                  textAlign: TextAlign.end,
                  style: AppText.detail,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
