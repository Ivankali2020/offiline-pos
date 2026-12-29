import 'package:abpos/controllers/product_controller.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// The bell of the Home tab. Its number is how many notifications there are, and
/// a tap lists them.
class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key, required this.onOpenProducts});

  /// Opens the products that a notification is about.
  final ValueChanged<StockFilter> onOpenProducts;

  Future<void> _open(BuildContext context) async {
    final filter = await AppBottomSheet.show<StockFilter>(
      context,
      title: 'notifications'.tr,
      child: const _NotificationList(),
    );
    if (filter != null) onOpenProducts(filter);
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final count = _findNotifications().length;

      return IconButton(
        tooltip: 'notifications'.tr,
        icon: Badge.count(
          count: count,
          isLabelVisible: count > 0,
          child: const Icon(LucideIcons.bell, size: 20),
        ),
        onPressed: () => _open(context),
      );
    });
  }
}

typedef _Notification = ({StockFilter filter, IconData icon, String text});

/// Only the ones with products. [formatCount] needs the noun.
List<_Notification> _findNotifications() {
  final products = Get.find<ProductController>();
  return [
    for (final (filter, icon, noun) in const [
      (StockFilter.out, LucideIcons.packageX, 'out_of_stock'),
      (StockFilter.expiring, LucideIcons.calendarClock, 'expiring'),
    ])
      if (products.countStock(filter) case final count when count > 0)
        (filter: filter, icon: icon, text: formatCount(noun, count)),
  ];
}

/// Closes the sheet with the filter of the tapped notification.
class _NotificationList extends StatelessWidget {
  const _NotificationList();

  @override
  Widget build(BuildContext context) {
    final notifications = _findNotifications();
    if (notifications.isEmpty) {
      return AppEmptyState(
        icon: LucideIcons.bell,
        message: 'no_notifications'.tr,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.sm,
      children: [
        for (final notification in notifications)
          AppListTile(
            title: notification.text,
            icon: notification.icon,
            onTap: () => Get.back(result: notification.filter),
          ),
      ],
    );
  }
}
