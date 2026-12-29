import 'package:abpos/controllers/cart_controller.dart';
import 'package:abpos/models/order_product.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:abpos/widgets/quantity_stepper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// What is in the cart. A sheet on phones, the right side on wide screens.
class CartPanel extends StatelessWidget {
  const CartPanel({super.key, required this.onCheckout});

  final VoidCallback onCheckout;

  @override
  Widget build(BuildContext context) {
    final cart = Get.find<CartController>();

    return Obx(() {
      if (cart.items.isEmpty) {
        return AppEmptyState(
          icon: LucideIcons.shoppingCart,
          message: 'cart_is_empty'.tr,
        );
      }

      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, parts) in cart.saleLines.indexed) ...[
            _CartLine(
              parts: parts,
              max: cart.maxQuantity(cart.items[index]),
              onChange: (delta) => cart.updateQuantity(index, delta),
              onSet: (quantity) => cart.setQuantity(index, quantity),
            ),
            const Divider(),
          ],
          const SizedBox(height: AppSpace.md),
          Row(
            children: [
              Expanded(child: Text('subtotal'.tr, style: AppText.body)),
              Text(formatMoney(cart.subTotal), style: AppText.title),
            ],
          ),
          const SizedBox(height: AppSpace.lg),
          ElevatedButton(onPressed: onCheckout, child: Text('checkout'.tr)),
        ],
      );
    });
  }
}

class _CartLine extends StatelessWidget {
  const _CartLine({
    required this.parts,
    required this.max,
    required this.onChange,
    required this.onSet,
  });

  /// One for each price.
  final List<OrderProduct> parts;

  /// Null when the product is no longer in the catalog.
  final int? max;
  final ValueChanged<int> onChange;
  final ValueChanged<int> onSet;

  @override
  Widget build(BuildContext context) {
    final item = parts.first;
    final variant = item.variantName?.trim() ?? '';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  variant.isEmpty
                      ? item.productName ?? '-'
                      : '${item.productName} · $variant',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  // Like the name on a product card.
                  style: AppText.strong.copyWith(height: 1.6),
                ),
                if (item.unitName != null || parts.length > 1)
                  for (final part in parts)
                    Text(
                      formatPricedQuantity(
                        part.quantity,
                        part.price,
                        part.unitName,
                      ),
                      style: AppText.detail,
                    ),
                Text(
                  formatMoney(
                    parts.fold<double>(
                      0,
                      (sum, part) => sum + part.price * part.quantity,
                    ),
                  ),
                  style: AppText.detail,
                ),
              ],
            ),
          ),
          QuantityStepper(
            quantity: parts.fold(0, (sum, part) => sum + part.quantity),
            max: max,
            onChange: onChange,
            onSet: onSet,
          ),
        ],
      ),
    );
  }
}
