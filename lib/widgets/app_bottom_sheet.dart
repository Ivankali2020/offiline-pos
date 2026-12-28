import 'package:abpos/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The frame of every sheet: a title that stays in place and content that
/// scrolls under it.
class AppBottomSheet extends StatelessWidget {
  const AppBottomSheet({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
  });

  final String title;
  final Widget child;
  final Widget? trailing;

  static Future<T?> show<T>(
    BuildContext context, {
    required String title,
    Widget? trailing,
    required Widget child,
  }) {
    return Get.bottomSheet<T>(
      AppBottomSheet(title: title, trailing: trailing, child: child),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      child: Material(
        color: AppColors.surface,
        clipBehavior: Clip.antiAlias,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.card),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.lg,
                  AppSpace.lg,
                  AppSpace.lg,
                  AppSpace.md,
                ),
                child: Row(
                  children: [
                    Expanded(child: Text(title, style: AppText.title)),
                    ?trailing,
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.lg,
                    // Room for the floating label of a first text field.
                    AppSpace.sm,
                    AppSpace.lg,
                    AppSpace.lg,
                  ),
                  child: child,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
