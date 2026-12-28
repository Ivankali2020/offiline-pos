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
          for (final (index, item) in cart.items.indexed) ...[
            _CartLine(
              item: item,
              max: cart.maxQuantity(item),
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
    required this.item,
    required this.max,
    required this.onChange,
    required this.onSet,
  });

  final OrderProduct item;

  /// Null when the product is no longer in the catalog.
  final int? max;
  final ValueChanged<int> onChange;
  final ValueChanged<int> onSet;

  @override
  Widget build(BuildContext context) {
    final variant = item.variantName?.trim() ?? '';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  variant.isEmpty
                      ? item.productName ?? '-'
                      : '${item.productName} · $variant',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.strong,
                ),
                if (item.unitName case final unit?)
                  Text(
                    formatPricedQuantity(item.quantity, item.price, unit),
                    style: AppText.detail,
                  ),
                Text(
                  formatMoney(item.price * item.quantity),
                  style: AppText.detail,
                ),
              ],
            ),
          ),
          QuantityStepper(
            quantity: item.quantity,
            max: max,
            onChange: onChange,
            onSet: onSet,
          ),
        ],
      ),
    );
  }
}
