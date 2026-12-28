import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:abpos/widgets/form/form_action_buttons.dart';
import 'package:flutter/material.dart';

/// Asks before doing something. Returns true for yes, false for the cancel
/// button and null when the sheet was closed without an answer.
Future<bool?> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String? cancelLabel,
  bool isDestructive = false,
}) {
  return AppBottomSheet.show<bool>(
    context,
    title: title,
    child: Builder(
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.lg,
        children: [
          Text(message, style: AppText.body),
          FormActionButtons(
            cancelLabel: cancelLabel,
            confirmLabel: confirmLabel,
            isDestructive: isDestructive,
            onCancel: () => Navigator.pop(context, false),
            onConfirm: () => Navigator.pop(context, true),
          ),
        ],
      ),
    ),
  );
}
