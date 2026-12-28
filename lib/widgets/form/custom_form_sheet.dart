import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:flutter/material.dart';

/// Old name of [AppBottomSheet], for pages that are not redesigned yet.
/// [subtitle] is no longer shown.
class CustomFormSheet extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;

  const CustomFormSheet({
    super.key,
    required this.title,
    this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AppBottomSheet(title: title, child: child);
  }
}
