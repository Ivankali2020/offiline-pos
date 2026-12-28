import 'package:abpos/controllers/order_controller.dart';
import 'package:abpos/models/order.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_date_list.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// The first step of a return: the order that something came back from.
class ReturnOrderPickerPage extends StatefulWidget {
  const ReturnOrderPickerPage({super.key});

  @override
  State<ReturnOrderPickerPage> createState() => _ReturnOrderPickerPageState();
}

class _ReturnOrderPickerPageState extends State<ReturnOrderPickerPage> {
  final _controller = Get.find<OrderController>();

  /// Not the search of the Orders tab, which would stay filtered.
  String _query = '';

  List<Order> _findOrders() {
    final query = _query.trim().toLowerCase();
    return _controller.orders.where((order) {
      final summary = _controller.summaryOf(order);
      return summary.quantity > 0 &&
          [
            order.invoiceNumber,
            order.customerName ?? '',
            order.customerPhone ?? '',
            summary.items,
          ].any((text) => text.toLowerCase().contains(query));
    }).toList();
  }

  Future<void> _select(Order order) async {
    final products = await _controller.getOrderProducts(order.id!);
    // Saving the return goes back to the list of returns.
    Get.offNamed(
      AppRoutes.orderReturnCreate,
      arguments: {'order': order, 'products': products},
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'select_order'.tr,
      search: AppSearch(
        hint: 'search_orders_hint'.tr,
        onChanged: (value) => setState(() => _query = value),
        canScan: true,
      ),
      body: Obx(
        () => AppDateList(
          items: _findOrders(),
          dateOf: (order) => order.createdAt,
          describe: (orders) => [formatCount('order', orders.length)],
          empty: AppEmptyState(
            icon: LucideIcons.receipt,
            message: 'no_matching_orders'.tr,
          ),
          itemBuilder: (order) {
            final customer = order.customerName?.trim() ?? '';
            return AppListTile(
              title: order.invoiceNumber,
              detail: [
                formatCount('item', _controller.summaryOf(order).quantity),
                customer.isEmpty ? 'walk_in'.tr : customer,
              ].join(' · '),
              value: formatMoney(order.totalPrice),
              onTap: () => _select(order),
            );
          },
        ),
      ),
    );
  }
}
