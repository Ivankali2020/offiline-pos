import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/receipt_card.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Shows the top and the bottom of a receipt while the texts are typed.
class ReceiptPreview extends StatelessWidget {
  const ReceiptPreview({
    super.key,
    required this.storeName,
    required this.header,
    required this.phone,
    required this.address,
    required this.footer,
  });

  final TextEditingController storeName;
  final TextEditingController header;
  final TextEditingController phone;
  final TextEditingController address;
  final TextEditingController footer;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.lg),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: ListenableBuilder(
        listenable: Listenable.merge([
          storeName,
          header,
          phone,
          address,
          footer,
        ]),
        builder: (context, _) => Column(
          spacing: 4,
          children: [
            _buildLine(textOr(storeName.text, 'AB POS'), AppText.title),
            _buildLine(textOr(header.text, 'thermal_sales_receipt'.tr)),
            for (final optional in [phone.text.trim(), address.text.trim()])
              if (optional.isNotEmpty) _buildLine(optional),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpace.md),
              child: PerforatedDivider(),
            ),
            _buildLine(textOr(footer.text, 'please_come_again'.tr)),
          ],
        ),
      ),
    );
  }

  static Widget _buildLine(String text, [TextStyle style = AppText.detail]) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: style.copyWith(fontFamily: 'monospace'),
    );
  }
}
