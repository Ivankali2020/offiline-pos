import 'package:abpos/controllers/order_return_controller.dart';
import 'package:abpos/models/order.dart';
import 'package:abpos/models/order_product.dart';
import 'package:abpos/models/order_return_product.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/utils/validators.dart';
import 'package:abpos/widgets/app_bottom_action_bar.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_small_button.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:abpos/widgets/form/custom_text_field.dart';
import 'package:abpos/widgets/quantity_stepper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// A return of some products of one order. Opened with
/// `{'order': Order, 'products': List<OrderProduct>}`.
class OrderReturnFormPage extends StatefulWidget {
  const OrderReturnFormPage({super.key});

  @override
  State<OrderReturnFormPage> createState() => _OrderReturnFormPageState();
}

class _OrderReturnFormPageState extends State<OrderReturnFormPage> {
  final _controller = Get.put(OrderReturnController());
  late final Order _order;
  late final List<_ReturnLine> _lines;
  bool _isSaving = false;

  double get _refund => _lines.fold(0.0, (sum, line) => sum + line.refund);
  int get _quantity => _lines.fold(0, (sum, line) => sum + line.quantity);

  @override
  void initState() {
    super.initState();
    final {
      'order': order as Order,
      'products': products as List<OrderProduct>,
    } = Get.arguments as Map<String, dynamic>;
    _order = order;
    _lines = [
      for (final product in products)
        // The others came back earlier.
        if (product.quantity > 0) _ReturnLine(product),
    ];
  }

  @override
  void dispose() {
    for (final line in _lines) {
      line.reason.dispose();
    }
    super.dispose();
  }

  void _returnAll() => setState(() {
    for (final line in _lines) {
      line.quantity = line.product.quantity;
    }
  });

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      await _controller.createReturn(_order, [
        for (final line in _lines)
          if (line.quantity > 0)
            OrderReturnProduct(
              orderReturnId: 0,
              orderProductId: line.product.id!,
              quantity: line.quantity,
              unitRefundAmount: line.product.price,
              totalRefundAmount: line.refund,
              isRestocked: line.isRestocked,
              individualReason: textOrNull(line.reason.text),
            ),
      ]);
      if (!mounted) return;
      Navigator.pop(context);
      Get.snackbar('success'.tr, 'return_created'.tr);
    } catch (error, stack) {
      debugPrint('Saving the return failed: $error\n$stack');
      Get.snackbar('error'.tr, 'save_failed'.tr);
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final customer = _order.customerName?.trim() ?? '';

    return AppPage(
      title: 'create_return'.tr,
      summary: AppSummary([
        _order.invoiceNumber,
        if (customer.isNotEmpty) customer,
      ]),
      bottomBar: _lines.isEmpty
          ? null
          : AppBottomActionBar(
              summaryLabel: 'total_refund'.tr,
              summaryValue: formatMoney(_refund),
              actionLabel: 'confirm_return'.tr,
              onPressed: _quantity == 0 || _isSaving ? null : _save,
            ),
      body: _lines.isEmpty
          ? AppEmptyState(
              icon: LucideIcons.undo2,
              message: 'nothing_to_return'.tr,
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpace.lg),
              child: AppSection(
                title: 'items'.tr,
                trailing: AppSmallButton(
                  icon: LucideIcons.undo2,
                  label: 'return_all'.tr,
                  onPressed: _returnAll,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (index, line) in _lines.indexed) ...[
                      if (index > 0) const Divider(height: AppSpace.lg * 2),
                      _buildLine(line),
                    ],
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildLine(_ReturnLine line) {
    final product = line.product;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(product.label, style: AppText.strong),
                  Text(
                    '${product.quantity} × ${formatMoney(product.price)}',
                    style: AppText.detail,
                  ),
                ],
              ),
            ),
            QuantityStepper(
              quantity: line.quantity,
              canBeZero: true,
              canAdd: line.quantity < product.quantity,
              onChange: (delta) => setState(() => line.quantity += delta),
            ),
          ],
        ),
        if (line.quantity > 0) ...[
          SwitchListTile(
            value: line.isRestocked,
            onChanged: (value) => setState(() => line.isRestocked = value),
            contentPadding: EdgeInsets.zero,
            title: Text('restock_item'.tr, style: AppText.body),
          ),
          const SizedBox(height: AppSpace.md),
          CustomTextField(controller: line.reason, label: 'reason'.tr),
        ],
      ],
    );
  }
}

/// One product of the order, with what comes back of it.
class _ReturnLine {
  _ReturnLine(this.product);

  final OrderProduct product;
  final reason = TextEditingController();
  int quantity = 0;
  bool isRestocked = true;

  double get refund => product.price * quantity;
}
