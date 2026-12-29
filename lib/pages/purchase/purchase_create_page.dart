import 'package:abpos/controllers/payment_controller.dart';
import 'package:abpos/controllers/purchase_cart_controller.dart';
import 'package:abpos/controllers/purchase_controller.dart';
import 'package:abpos/models/purchase_product.dart';
import 'package:abpos/pages/purchase/purchase_detail_page.dart';
import 'package:abpos/pages/purchase/purchase_line_form.dart';
import 'package:abpos/pages/purchase/purchase_payment_form.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/utils/validators.dart';
import 'package:abpos/widgets/app_bottom_action_bar.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:abpos/widgets/form/add_button.dart';
import 'package:abpos/widgets/form/custom_text_field.dart';
import 'package:abpos/widgets/form/payment_field.dart';
import 'package:abpos/widgets/form/supplier_field.dart';
import 'package:abpos/widgets/quantity_stepper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// A new purchase. It is saved as pending; its page adds it to the stock.
class PurchaseCreatePage extends StatefulWidget {
  const PurchaseCreatePage({super.key});

  @override
  State<PurchaseCreatePage> createState() => _PurchaseCreatePageState();
}

class _PurchaseCreatePageState extends State<PurchaseCreatePage> {
  final _formKey = GlobalKey<FormState>();
  final _cart = Get.find<PurchaseCartController>();
  final _paid = TextEditingController();
  final _note = TextEditingController();
  int? _supplierId;
  int? _paymentId = Get.find<PaymentController>().cash?.id;
  bool _isSaving = false;

  double get _paidAmount => double.tryParse(_paid.text.trim()) ?? 0;

  @override
  void initState() {
    super.initState();
    _cart.clearCart();
  }

  @override
  void dispose() {
    _paid.dispose();
    _note.dispose();
    super.dispose();
  }

  /// Empty means nothing is paid yet.
  String? _validatePaid(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    // The total is shown without decimals, so allow the rounded amount.
    return requiredPrice(value) ??
        (_paidAmount > _cart.totalAmount.ceil() ? 'paid_above_total'.tr : null);
  }

  void _addProducts() => Get.toNamed(AppRoutes.purchaseProductPicker);

  Future<void> _editLine(int index, PurchaseProduct item) async {
    final line = await PurchaseLineForm.show(
      context,
      title: item.label,
      line: _cart.lineOf(item),
      units: _cart.unitsOf(item),
    );
    if (line != null) _cart.updateLine(index, line);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      final note = _note.text.trim();
      final purchase = await Get.find<PurchaseController>().createPurchase(
        _cart.items.toList(),
        supplierId: _supplierId,
        paidAmount: _paidAmount,
        paymentId: _paymentId,
        note: note.isEmpty ? null : note,
      );
      Get.off(() => PurchaseDetailPage(purchase: purchase));
    } catch (error, stack) {
      debugPrint('Saving the purchase failed: $error\n$stack');
      Get.snackbar('error'.tr, 'save_failed'.tr);
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'new_purchase'.tr,
      bottomBar: Obx(
        () => AppBottomActionBar(
          summaryLabel: formatCount('item', _cart.totalQuantity),
          summaryValue: formatMoney(_cart.totalAmount),
          actionLabel: 'save'.tr,
          onPressed: _cart.items.isEmpty || _isSaving ? null : _save,
        ),
      ),
      body: Form(
        key: _formKey,
        // An error goes away as soon as it is corrected.
        autovalidateMode: AutovalidateMode.onUserInteractionIfError,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpace.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.md,
            children: [
              AppSection(title: 'items'.tr, child: Obx(_buildItems)),
              _buildDetails(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildItems() {
    if (_cart.items.isEmpty) {
      return AppEmptyState(
        icon: LucideIcons.packagePlus,
        message: 'no_products_selected_yet'.tr,
        actionLabel: 'add_products'.tr,
        onAction: _addProducts,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, item) in _cart.items.indexed) ...[
          _PurchaseLineTile(
            item: item,
            onChange: (delta) => _cart.updateQuantity(index, delta),
            onEdit: () => _editLine(index, item),
            onRemove: () => _cart.updateQuantity(index, -item.invoiceQuantity),
          ),
          const Divider(height: AppSpace.lg),
        ],
        AddButton(label: 'add_products'.tr, onPressed: _addProducts),
      ],
    );
  }

  Widget _buildDetails() {
    return AppSection(
      title: 'basic_information'.tr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.xl,
        children: [
          SupplierField(
            supplierId: _supplierId,
            onChanged: (id) => setState(() => _supplierId = id),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.sm,
            children: [
              CustomTextField(
                controller: _paid,
                label: 'paid'.tr,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: _validatePaid,
              ),
              Obx(() {
                final total = _cart.totalAmount;
                return ListenableBuilder(
                  listenable: _paid,
                  builder: (context, _) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpace.lg,
                    children: [
                      DueText(total - _paidAmount),
                      if (_paidAmount > 0)
                        PaymentField(
                          paymentId: _paymentId,
                          onChanged: (id) => setState(() => _paymentId = id),
                        ),
                    ],
                  ),
                );
              }),
            ],
          ),
          CustomTextField(controller: _note, label: 'note'.tr, maxLines: 3),
        ],
      ),
    );
  }
}

class _PurchaseLineTile extends StatelessWidget {
  const _PurchaseLineTile({
    required this.item,
    required this.onChange,
    required this.onEdit,
    required this.onRemove,
  });

  final PurchaseProduct item;
  final ValueChanged<int> onChange;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onEdit,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(
                      item.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.strong,
                    ),
                    if (item.unitName case final unit?)
                      Text(
                        item.isInBiggerUnit
                            ? '${item.invoiceQuantity} $unit = '
                                  '${formatNumber(item.quantity)} '
                                  '${item.baseUnitName}'
                            : unit,
                        style: AppText.detail,
                      ),
                    Text(
                      '${'cost'.tr} ${formatMoney(item.costPrice)} · '
                      '${'sell'.tr} ${formatMoney(item.sellPrice ?? 0)}',
                      style: AppText.detail,
                    ),
                    if (item.batchLabel case final batch?)
                      Text(batch, style: AppText.detail),
                  ],
                ),
              ),
              AppMenuButton(
                items: [AppMenuItem.edit(onEdit), AppMenuItem.delete(onRemove)],
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              QuantityStepper(
                quantity: item.invoiceQuantity,
                onChange: onChange,
              ),
              Text(formatMoney(item.totalCost), style: AppText.strong),
            ],
          ),
        ],
      ),
    );
  }
}
