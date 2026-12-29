import 'package:abpos/models/purchase.dart';
import 'package:abpos/pages/purchase/purchase_detail_page.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_record_card.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// One purchase of the list: who sold it, how much, and what is still to pay.
class PurchaseCard extends StatelessWidget {
  const PurchaseCard({super.key, required this.purchase});

  final Purchase purchase;

  @override
  Widget build(BuildContext context) {
    final supplier = purchase.supplierName?.trim() ?? '';

    return AppRecordCard(
      title: purchase.invoiceNumber,
      badge: StatusBadge(purchase.status),
      facts: [
        AppFact(LucideIcons.clock, formatDateTime(purchase.createdAt)),
        if (supplier.isNotEmpty) AppFact(LucideIcons.truck, supplier),
      ],
      details: [
        AppFact(
          LucideIcons.package,
          formatCount('item', purchase.totalQuantity),
        ),
        if (purchase.paidAmount > 0)
          AppFact(
            LucideIcons.wallet,
            '${'paid'.tr} ${formatMoney(purchase.paidAmount)}',
          ),
      ],
      amount: formatMoney(purchase.totalAmount),
      amountDetail: purchase.dueAmount > 0
          ? '${'due'.tr} ${formatMoney(purchase.dueAmount)}'
          : null,
      amountDetailColor: AppColors.warning,
      onTap: () => Get.to(() => PurchaseDetailPage(purchase: purchase)),
    );
  }
}
