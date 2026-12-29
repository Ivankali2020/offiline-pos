import 'package:abpos/controllers/order_controller.dart';
import 'package:abpos/controllers/order_return_controller.dart';
import 'package:abpos/controllers/payment_controller.dart';
import 'package:abpos/models/order.dart';
import 'package:abpos/models/order_product.dart';
import 'package:abpos/models/order_return_product.dart';
import 'package:abpos/models/refund_terms.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/utils/validators.dart';
import 'package:abpos/widgets/app_bottom_action_bar.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_details.dart';
import 'package:abpos/widgets/app_loading.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_small_button.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:abpos/widgets/form/custom_text_field.dart';
import 'package:abpos/widgets/form/payment_field.dart';
import 'package:abpos/widgets/quantity_stepper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// A return of some products of the order passed as the route argument.
class OrderReturnFormPage extends StatefulWidget {
  const OrderReturnFormPage({super.key});

  @override
  State<OrderReturnFormPage> createState() => _OrderReturnFormPageState();
}

class _OrderReturnFormPageState extends State<OrderReturnFormPage> {
  final _controller = Get.put(OrderReturnController());
  final _order = Get.arguments as Order;
  final _lines = <_ReturnLine>[];
  late final RefundTerms _terms;
  late int? _paymentId =
      _order.paymentId ?? Get.find<PaymentController>().cash?.id;
  bool _isLoading = true;
  bool _isSaving = false;

  int get _quantity => _lines.fold(0, (sum, line) => sum + line.quantity);
  double get _price => _lines.fold(0.0, (sum, line) => sum + line.price);
  double get _refund => _price * _terms.shareOf(_price);

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// The order may have had a return since the page before this one opened, so
  /// this reads it again.
  Future<void> _load() async {
    final id = _order.id!;
    final products = await Get.find<OrderController>().getOrderProducts(id);
    final terms = await _controller.getRefundTerms(id);
    if (!mounted) return;
    setState(() {
      _terms = terms;
      _lines.addAll([
        for (final product in products)
          // The others came back earlier.
          if (product.quantity > 0) _ReturnLine(product),
      ]);
      _isLoading = false;
    });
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
              isRestocked: line.isRestocked,
              individualReason: textOrNull(line.reason.text),
            ),
      ], paymentId: _paymentId);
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
      body: AppLoading(
        skeleton: const SingleChildScrollView(
          padding: EdgeInsets.all(AppSpace.lg),
          child: AppCard(
            padding: EdgeInsets.all(AppSpace.lg),
            child: SkeletonRows(count: 3),
          ),
        ),
        child: _isLoading
            ? null
            : _lines.isEmpty
            ? AppEmptyState(
                icon: LucideIcons.undo2,
                message: 'nothing_to_return'.tr,
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpace.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpace.md,
                  children: [
                    _buildItems(),
                    // Tells why the refund is lower than the prices.
                    if (_price - _refund >= 1) _buildDiscount(),
                    AppCard(
                      padding: const EdgeInsets.all(AppSpace.lg),
                      child: PaymentField(
                        paymentId: _paymentId,
                        onChanged: (id) => setState(() => _paymentId = id),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildItems() {
    return AppSection(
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
    );
  }

  Widget _buildDiscount() {
    return AppSection(
      title: 'total_refund'.tr,
      child: AppDetails({
        'subtotal'.tr: formatMoney(_price),
        'discount'.tr: formatMoney(_refund - _price),
        'total_refund'.tr: formatMoney(_refund),
      }),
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
                    formatPricedQuantity(
                      product.quantity,
                      product.price,
                      product.unitName,
                    ),
                    style: AppText.detail,
                  ),
                ],
              ),
            ),
            QuantityStepper(
              quantity: line.quantity,
              canBeZero: true,
              max: product.quantity,
              onChange: (delta) => setState(() => line.quantity += delta),
              onSet: (quantity) => setState(() => line.quantity = quantity),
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

  double get price => product.price * quantity;
}
