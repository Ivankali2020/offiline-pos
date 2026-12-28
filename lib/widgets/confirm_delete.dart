import 'dart:async';

import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:abpos/widgets/form/form_action_buttons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sqflite/sqflite.dart';

/// Asks before deleting, then runs [onConfirm].
///
/// Records that orders or purchases still point to cannot be deleted. The
/// database refuses, and this tells the user why.
Future<void> confirmDelete(
  BuildContext context, {
  required String title,
  required String name,
  required FutureOr<void> Function() onConfirm,
}) async {
  final confirmed = await AppBottomSheet.show<bool>(
    context,
    title: title,
    child: Builder(
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('delete_confirm_name'.tr.replaceAll('@name', name)),
          const SizedBox(height: 16),
          FormActionButtons(
            confirmLabel: 'delete'.tr,
            isDestructive: true,
            onConfirm: () => Navigator.pop(context, true),
          ),
        ],
      ),
    ),
  );
  if (confirmed != true) return;

  try {
    await onConfirm();
  } on DatabaseException {
    showInUseError(name);
  }
}

/// Tells that [name] cannot be deleted because other records point to it.
void showInUseError(String name) {
  Get.snackbar('error'.tr, 'delete_in_use_error'.trParams({'name': name}));
}
