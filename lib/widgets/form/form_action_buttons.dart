import 'package:abpos/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The cancel and confirm buttons of a form or a question.
class FormActionButtons extends StatelessWidget {
  final String? cancelLabel;
  final String? confirmLabel;
  final VoidCallback? onCancel;
  final VoidCallback onConfirm;
  final bool isDestructive;
  final bool isLoading;
  final IconData? confirmIcon;

  const FormActionButtons({
    super.key,
    this.cancelLabel,
    this.confirmLabel,
    this.onCancel,
    required this.onConfirm,
    this.isDestructive = false,
    this.isLoading = false,
    this.confirmIcon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: isLoading ? null : (onCancel ?? () => Get.back()),
            child: Text(cancelLabel ?? 'cancel'.tr),
          ),
        ),
        const SizedBox(width: AppSpace.md),
        Expanded(child: _buildConfirmButton()),
      ],
    );
  }

  Widget _buildConfirmButton() {
    final style = isDestructive
        ? ElevatedButton.styleFrom(backgroundColor: AppColors.danger)
        : null;
    final label = Text(confirmLabel ?? 'save'.tr);

    if (isLoading) {
      return ElevatedButton(
        onPressed: null,
        style: style,
        child: const SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    if (confirmIcon != null) {
      return ElevatedButton.icon(
        onPressed: onConfirm,
        style: style,
        icon: Icon(confirmIcon, size: 18),
        label: label,
      );
    }

    return ElevatedButton(onPressed: onConfirm, style: style, child: label);
  }
}
