import 'package:abpos/controllers/cash_register_controller.dart';
import 'package:abpos/controllers/payment_controller.dart';
import 'package:abpos/controllers/purchase_controller.dart';
import 'package:abpos/data/repositories/order_filter.dart' show dayOf;
import 'package:abpos/models/cash_register.dart';
import 'package:abpos/models/register_movement.dart';
import 'package:abpos/pages/cash_register/register_report.dart';
import 'package:abpos/pages/order/order_detail_page.dart';
import 'package:abpos/pages/purchase/purchase_detail_page.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_list_view.dart';
import 'package:abpos/widgets/app_loading.dart';
import 'package:abpos/widgets/app_record_card.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// What moved in [register], newest first, under some cards about it.
class RegisterMovementList extends StatelessWidget {
  const RegisterMovementList({
    super.key,
    required this.register,
    required this.cards,
    required this.movements,
    this.action,
  });

  final CashRegister register;
  final List<Widget> cards;

  /// Null while they load.
  final List<RegisterMovement>? movements;

  /// A button next to the title of the movements.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final movements = this.movements;

    return AppListView<Object>(
      isLoading: movements == null,
      skeletonHeader: const AppCard(
        padding: EdgeInsets.all(AppSpace.lg),
        child: SkeletonRows(count: 3),
      ),
      items: [
        ...cards,
        _buildTitle(),
        if (movements != null && movements.isEmpty)
          Text('register_no_movements'.tr, style: AppText.detail),
        ...?movements,
      ],
      empty: const SizedBox.shrink(),
      itemBuilder: (item) => item is RegisterMovement
          ? _MovementCard(movement: item, openedAt: register.openedAt)
          : item as Widget,
    );
  }

  Widget _buildTitle() {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.sm),
      child: Row(
        spacing: AppSpace.md,
        children: [
          Expanded(child: Text('register_movements'.tr, style: AppText.strong)),
          ?action,
        ],
      ),
    );
  }
}

class _MovementCard extends StatelessWidget {
  const _MovementCard({required this.movement, required this.openedAt});

  final RegisterMovement movement;
  final String openedAt;

  String get _label => switch (movement.type) {
    RegisterMovementType.sale => 'register_sale',
    RegisterMovementType.refund => 'register_refund',
    RegisterMovementType.expense => 'register_expense',
    RegisterMovementType.purchase => 'register_to_suppliers',
    RegisterMovementType.cashIn => 'register_cash_in',
    RegisterMovementType.cashOut => 'register_cash_out',
  }.tr;

  /// With the date when it was not on the day of the opening.
  String get _time => dayOf(movement.createdAt) == dayOf(openedAt)
      ? formatTime(DateTime.parse(movement.createdAt))
      : formatDateTime(movement.createdAt);

  VoidCallback? get _onTap {
    final RegisterMovement(:orderId, :purchaseId) = movement;
    if (orderId != null) return () => OrderDetailPage.open(orderId);
    if (purchaseId != null) return () => _openPurchase(purchaseId);
    return null;
  }

  Future<void> _openPurchase(int id) async {
    final purchase = Get.find<PurchaseController>().purchases.firstWhereOrNull(
      (purchase) => purchase.id == id,
    );
    if (purchase == null) return;
    await Get.to(() => PurchaseDetailPage(purchase: purchase));
    // A payment may have been added or deleted there.
    await Get.find<CashRegisterController>().load();
  }

  @override
  Widget build(BuildContext context) {
    final invoiceNumber = movement.invoiceNumber;
    final note = movement.note?.trim() ?? '';

    return AppCard(
      onTap: _onTap,
      padding: const EdgeInsets.all(AppSpace.lg),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.sm,
              children: [
                Text(_label, style: AppText.strong),
                Wrap(
                  spacing: AppSpace.md,
                  runSpacing: 4,
                  children: [
                    AppFact(LucideIcons.clock, _time),
                    if (invoiceNumber != null)
                      AppFact(LucideIcons.receipt, invoiceNumber),
                    if (!movement.isCash)
                      AppFact(
                        LucideIcons.wallet,
                        Get.find<PaymentController>().paymentName(
                          movement.paymentId,
                        ),
                      ),
                  ],
                ),
                if (note.isNotEmpty) Text(note, style: AppText.detail),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.md),
          Text(formatSigned(movement.amount), style: AppText.strong),
        ],
      ),
    );
  }
}
