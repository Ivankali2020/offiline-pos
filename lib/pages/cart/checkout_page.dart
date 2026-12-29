import 'dart:io';

import 'package:abpos/controllers/cart_controller.dart';
import 'package:abpos/controllers/order_controller.dart';
import 'package:abpos/controllers/payment_controller.dart';
import 'package:abpos/controllers/product_controller.dart';
import 'package:abpos/data/repositories/stock_repository.dart';
import 'package:abpos/models/payment.dart';
import 'package:abpos/pages/order/order_detail_page.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/utils/validators.dart';
import 'package:abpos/widgets/app_bottom_action_bar.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:abpos/widgets/form/custom_nav_selector.dart';
import 'package:abpos/widgets/form/custom_text_field.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Payment and optional details of a sale. Only the received amount is needed.
class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final _cart = Get.find<CartController>();
  final _orders = Get.find<OrderController>();
  final _payments = Get.find<PaymentController>();
  final _formKey = GlobalKey<FormState>();

  late final _received = _numberField(_cart.receivedAmount);
  late final _discount = _numberField(_cart.discountValue);
  late final _delivery = _numberField(_cart.deliveryFees);
  late final _tax = _taxField(_cart);
  late final _name = _textField(_cart.customerName);
  late final _phone = _textField(_cart.customerPhone);
  late final _note = _textField(_cart.note);
  late final Worker _paymentWorker;

  bool _isSaving = false;

  /// Text fields write to the cart, so leaving the page loses nothing.
  static TextEditingController _textField(RxString value) {
    final field = TextEditingController(text: value.value);
    return field..addListener(() => value.value = field.text);
  }

  static TextEditingController _numberField(RxDouble value) {
    final field = TextEditingController(
      text: value.value == 0 ? '' : value.value.toStringAsFixed(0),
    );
    return field..addListener(
      () => value.value = double.tryParse(field.text.trim()) ?? 0,
    );
  }

  /// Starts with the default of the settings.
  static TextEditingController _taxField(CartController cart) {
    final rate = cart.taxRate;
    final field = TextEditingController(
      text: rate == 0 ? '' : formatForInput(rate),
    );
    return field..addListener(
      () => cart.customTaxRate.value = double.tryParse(field.text.trim()) ?? 0,
    );
  }

  @override
  void initState() {
    super.initState();
    _paymentWorker = everAll([
      _payments.payments,
      _payments.accounts,
    ], (_) => _checkPayment());
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkPayment());
  }

  @override
  void dispose() {
    _paymentWorker.dispose();
    for (final field in [
      _received,
      _discount,
      _delivery,
      _tax,
      _name,
      _phone,
      _note,
    ]) {
      field.dispose();
    }
    super.dispose();
  }

  Payment? get _selectedPayment => _payments.publishedPayments.firstWhereOrNull(
    (payment) => payment.id == _cart.selectedPaymentId.value,
  );

  /// Makes sure the selected payment and account still exist.
  void _checkPayment() {
    final payment = _selectedPayment ?? _payments.cash;
    if (payment == null) return;

    final accounts = _payments.accountsForPayment(payment.id);
    final isKnown = accounts.any(
      (account) => account.id == _cart.selectedPaymentAccountId.value,
    );
    if (payment.id != _cart.selectedPaymentId.value || !isKnown) {
      _selectPayment(payment);
    }
  }

  void _selectPayment(Payment payment) {
    _cart.selectPayment(payment.id ?? 0);
    final accounts = _payments.accountsForPayment(payment.id);
    if (accounts.length == 1) _cart.selectPaymentAccount(accounts.first.id);
  }

  Future<void> _pickSaleDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _cart.saleDate.value ?? now,
      firstDate: DateTime(2020),
      lastDate: now,
    );
    if (picked == null) return;

    // An older sale keeps the current time, so sales of one day stay in order.
    _cart.saleDate.value = DateUtils.isSameDay(picked, now)
        ? null
        : DateTime(
            picked.year,
            picked.month,
            picked.day,
            now.hour,
            now.minute,
            now.second,
          );
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final file = await ImagePicker().pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (file != null) _cart.setPaymentImagePath(file.path);
  }

  Future<void> _completeSale() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;

    final payment = _selectedPayment;
    if (payment == null) {
      Get.snackbar('payment_required'.tr, 'choose_payment_error'.tr);
      return;
    }
    if (_payments.accountsForPayment(payment.id).isNotEmpty &&
        _cart.selectedPaymentAccountId.value == null) {
      Get.snackbar(
        'account_required'.tr,
        'choose_payment_account'.tr.replaceAll('@name', payment.label),
      );
      return;
    }

    // A second tap must not save the sale again.
    setState(() => _isSaving = true);
    try {
      final order = await _orders.checkout(
        _cart.items.toList(),
        customerName: _cart.customerName.value,
        customerPhone: _cart.customerPhone.value,
        subTotal: _cart.subTotal,
        deliveryFees: _cart.deliveryFees.value,
        totalPrice: _cart.totalAmount,
        tax: _cart.taxRate,
        taxPrice: _cart.taxAmount,
        givenAmount: _cart.receivedAmount.value,
        changeAmount: _cart.dueAmount < 0 ? -_cart.dueAmount : 0,
        paymentId: payment.id!,
        paymentAccountId: _cart.selectedPaymentAccountId.value,
        note: _cart.note.value,
        imagePath: _cart.paymentImagePath.value,
        saleDate: _cart.saleDate.value,
      );
      _cart.clearCart();
      Get.off(() => OrderDetailPage(order: order));
      Get.snackbar('success'.tr, 'order_completed'.tr);
    } on StockChangedException {
      await Get.find<ProductController>().loadProducts();
      Get.snackbar('error'.tr, 'stock_changed'.tr);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: AppSpace.sm);

    return AppPage(
      title: 'checkout'.tr,
      summary: Obx(
        () => AppSummary([formatCount('item', _cart.totalQuantity)]),
      ),
      bottomBar: Obx(
        () => AppBottomActionBar(
          summaryLabel: 'total'.tr,
          summaryValue: formatMoney(_cart.totalAmount),
          actionLabel: 'complete_sale'.tr,
          onPressed: _isSaving || _cart.items.isEmpty ? null : _completeSale,
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpace.lg),
          children: [
            _buildPayment(),
            gap,
            _buildDiscount(),
            gap,
            _buildCustomer(),
            gap,
            _buildNote(),
            gap,
            _buildTotals(),
          ],
        ),
      ),
    );
  }

  Widget _buildPayment() {
    return AppSection(
      title: 'payment_method'.tr,
      trailing: IconButton(
        tooltip: 'manage'.tr,
        icon: const Icon(LucideIcons.settings2, size: 18),
        onPressed: () => Get.toNamed(AppRoutes.payments),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Obx(() {
            final payments = _payments.publishedPayments;
            if (payments.isEmpty) {
              return AppEmptyState(
                icon: LucideIcons.wallet,
                message: 'no_payment_methods'.tr,
                actionLabel: 'open_payments'.tr,
                onAction: () => Get.toNamed(AppRoutes.payments),
              );
            }
            return _ChoiceRow(
              options: {
                for (final payment in payments)
                  payment.label: (
                    isSelected: payment.id == _cart.selectedPaymentId.value,
                    onTap: () => _selectPayment(payment),
                  ),
              },
            );
          }),
          Obx(() {
            final accounts = _payments.accountsForPayment(
              _cart.selectedPaymentId.value,
            );
            if (accounts.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: AppSpace.sm),
              child: _ChoiceRow(
                options: {
                  for (final account in accounts)
                    '${account.name} · ${account.number}': (
                      isSelected:
                          account.id == _cart.selectedPaymentAccountId.value,
                      onTap: () => _cart.selectPaymentAccount(account.id),
                    ),
                },
              ),
            );
          }),
          const SizedBox(height: AppSpace.lg),
          CustomTextField(
            label: 'received_amount'.tr,
            controller: _received,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            isRequired: true,
            validator: (value) {
              final amount = double.tryParse((value ?? '').trim()) ?? 0;
              if (amount <= 0) return 'received_amount_error'.tr;
              if (amount < _cart.totalAmount) {
                return 'received_amount_min_error'.tr;
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpace.sm),
          Obx(
            () => Wrap(
              spacing: AppSpace.sm,
              children: [
                for (final amount in _quickAmounts(_cart.totalAmount))
                  ActionChip(
                    label: Text(formatMoney(amount)),
                    onPressed: () => _received.text = amount.toStringAsFixed(0),
                  ),
              ],
            ),
          ),
          Obx(() {
            final due = _cart.dueAmount;
            if (_cart.receivedAmount.value == 0) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: AppSpace.sm),
              child: _AmountRow(
                label: due > 0 ? 'due_amount'.tr : 'change_amount'.tr,
                amount: due.abs(),
                color: due > 0 ? AppColors.warning : AppColors.success,
              ),
            );
          }),
        ],
      ),
    );
  }

  /// The exact total, then the next round amounts a customer may hand over.
  static List<double> _quickAmounts(double total) {
    if (total <= 0) return const [];
    return {
      total,
      for (final step in [1000, 5000, 10000])
        (total / step).ceil() * step * 1.0,
    }.toList()..sort();
  }

  Widget _buildDiscount() {
    return AppSection(
      title: _cart.usesTax
          ? 'discount_tax_delivery'.tr
          : 'discount_delivery'.tr,
      isCollapsible: true,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: CustomTextField(
                  label: 'discount'.tr,
                  controller: _discount,
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              Obx(
                () => SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(value: false, label: Text(currencySymbol())),
                    const ButtonSegment(value: true, label: Text('%')),
                  ],
                  selected: {_cart.isPercentageDiscount.value},
                  onSelectionChanged: (value) =>
                      _cart.isPercentageDiscount.value = value.first,
                ),
              ),
            ],
          ),
          if (_cart.usesTax) ...[
            const SizedBox(height: AppSpace.lg),
            CustomTextField(
              label: 'tax_rate'.tr,
              controller: _tax,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: optionalPercent,
            ),
          ],
          const SizedBox(height: AppSpace.lg),
          CustomTextField(
            label: 'shipping_fees'.tr,
            controller: _delivery,
            keyboardType: TextInputType.number,
          ),
        ],
      ),
    );
  }

  Widget _buildCustomer() {
    return AppSection(
      title: 'customer_and_date'.tr,
      isCollapsible: true,
      child: Column(
        children: [
          CustomTextField(label: 'customer_name'.tr, controller: _name),
          const SizedBox(height: AppSpace.lg),
          CustomTextField(
            label: 'customer_phone'.tr,
            controller: _phone,
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: AppSpace.lg),
          Obx(
            () => CustomNavSelector(
              label: 'date'.tr,
              value: formatDate(_cart.saleDate.value ?? DateTime.now()),
              onTap: _pickSaleDate,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNote() {
    return AppSection(
      title: 'note_and_photo'.tr,
      isCollapsible: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CustomTextField(label: 'note'.tr, controller: _note, maxLines: 2),
          const SizedBox(height: AppSpace.lg),
          Text('payment_proof'.tr, style: AppText.detail),
          const SizedBox(height: AppSpace.sm),
          Obx(() {
            final path = _cart.paymentImagePath.value;
            if (path != null) {
              return Stack(
                alignment: Alignment.topRight,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    child: Image.file(
                      File(path),
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  IconButton.filled(
                    tooltip: 'remove'.tr,
                    icon: const Icon(LucideIcons.x, size: 18),
                    onPressed: () => _cart.setPaymentImagePath(null),
                  ),
                ],
              );
            }
            return Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(LucideIcons.camera, size: 18),
                    label: Text('camera'.tr),
                    onPressed: () => _pickPhoto(ImageSource.camera),
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(LucideIcons.image, size: 18),
                    label: Text('gallery'.tr),
                    onPressed: () => _pickPhoto(ImageSource.gallery),
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildTotals() {
    return AppSection(
      title: 'order_summary'.tr,
      child: Obx(
        () => Column(
          children: [
            _AmountRow(label: 'subtotal'.tr, amount: _cart.subTotal),
            if (_cart.discountAmount != 0)
              _AmountRow(label: 'discount'.tr, amount: -_cart.discountAmount),
            if (_cart.taxAmount != 0)
              _AmountRow(
                label: formatTaxLabel(_cart.taxRate),
                amount: _cart.taxAmount,
              ),
            if (_cart.deliveryFees.value != 0)
              _AmountRow(
                label: 'shipping_fees'.tr,
                amount: _cart.deliveryFees.value,
              ),
            const Divider(height: AppSpace.lg),
            _AmountRow(
              label: 'total'.tr,
              amount: _cart.totalAmount,
              color: AppColors.text,
            ),
          ],
        ),
      ),
    );
  }
}

typedef _Choice = ({bool isSelected, VoidCallback onTap});

class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({required this.options});

  final Map<String, _Choice> options;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpace.sm,
      children: [
        for (final MapEntry(key: label, value: choice) in options.entries)
          ChoiceChip(
            label: Text(label),
            selected: choice.isSelected,
            onSelected: (_) => choice.onTap(),
          ),
      ],
    );
  }
}

/// A label and an amount. With a [color] the amount stands out.
class _AmountRow extends StatelessWidget {
  const _AmountRow({required this.label, required this.amount, this.color});

  final String label;
  final double amount;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppText.body)),
          Text(
            formatMoney(amount),
            style: color == null
                ? AppText.body
                : AppText.strong.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
