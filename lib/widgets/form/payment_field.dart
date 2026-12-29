import 'package:abpos/controllers/payment_controller.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// How a refund or a supplier is paid, with the same chips as in Checkout.
class PaymentField extends StatelessWidget {
  const PaymentField({
    super.key,
    required this.paymentId,
    required this.onChanged,
  });

  final int? paymentId;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<PaymentController>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('payment_method'.tr, style: AppText.detail),
        Obx(
          () => Wrap(
            spacing: AppSpace.sm,
            children: [
              for (final payment in controller.payments)
                // A sale can have a method that was hidden after it.
                if (payment.isPublished || payment.id == paymentId)
                  ChoiceChip(
                    label: Text(payment.label),
                    selected: payment.id == paymentId,
                    onSelected: (_) => onChanged(payment.id),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}
