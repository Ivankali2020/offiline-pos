import 'dart:async';

import 'package:abpos/widgets/confirm_action.dart';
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
  final confirmed = await confirmAction(
    context,
    title: title,
    message: 'delete_confirm_name'.tr.replaceAll('@name', name),
    confirmLabel: 'delete'.tr,
    isDestructive: true,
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
