import 'package:abpos/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// The − 1 + buttons of a cart line. At 1 the minus becomes a delete button,
/// unless [canBeZero].
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.quantity,
    required this.onChange,
    this.canAdd = true,
    this.canBeZero = false,
  });

  final int quantity;
  final ValueChanged<int> onChange;
  final bool canAdd;
  final bool canBeZero;

  @override
  Widget build(BuildContext context) {
    final isLast = quantity <= 1 && !canBeZero;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: isLast ? 'remove_item'.tr : 'reduce_quantity'.tr,
          icon: Icon(
            isLast ? LucideIcons.trash2 : LucideIcons.minus,
            size: 18,
            color: isLast ? AppColors.danger : null,
          ),
          onPressed: quantity <= 0 ? null : () => onChange(-1),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 32),
          child: Text(
            '$quantity',
            textAlign: TextAlign.center,
            style: AppText.strong,
          ),
        ),
        IconButton(
          tooltip: 'add_quantity'.tr,
          icon: const Icon(LucideIcons.plus, size: 18),
          onPressed: canAdd ? () => onChange(1) : null,
        ),
      ],
    );
  }
}
