import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/quantity_form.dart';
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
    this.onSet,
    this.max,
    this.canBeZero = false,
  });

  final int quantity;

  /// Gets 1 or -1.
  final ValueChanged<int> onChange;

  /// Gets the quantity that was typed after a tap on the number. The number
  /// cannot be tapped without it.
  final ValueChanged<int>? onSet;

  /// Null for no limit.
  final int? max;
  final bool canBeZero;

  Future<void> _type(BuildContext context, ValueChanged<int> onSet) async {
    final typed = await QuantityForm.show(
      context,
      quantity: quantity,
      min: canBeZero ? 0 : 1,
      max: max,
    );
    if (typed != null) onSet(typed);
  }

  @override
  Widget build(BuildContext context) {
    final isLast = quantity <= 1 && !canBeZero;
    final max = this.max;
    final onSet = this.onSet;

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
        if (onSet == null)
          _buildNumber()
        else
          Tooltip(
            message: 'type_quantity'.tr,
            child: Material(
              shape: RoundedRectangleBorder(
                side: const BorderSide(color: AppColors.border),
                borderRadius: BorderRadius.circular(AppSpace.sm),
              ),
              clipBehavior: Clip.antiAlias,
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _type(context, onSet),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpace.sm),
                  child: _buildNumber(),
                ),
              ),
            ),
          ),
        IconButton(
          tooltip: 'add_quantity'.tr,
          icon: const Icon(LucideIcons.plus, size: 18),
          onPressed: max == null || quantity < max ? () => onChange(1) : null,
        ),
      ],
    );
  }

  Widget _buildNumber() {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 32),
      child: Text(
        '$quantity',
        textAlign: TextAlign.center,
        style: AppText.strong,
      ),
    );
  }
}
