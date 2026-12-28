import 'package:abpos/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// A small button inside a card, for example next to the title of an
/// `AppSection`.
class AppSmallButton extends StatelessWidget {
  const AppSmallButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        textStyle: AppText.detail
            .copyWith(fontWeight: FontWeight.w600)
            .withAppFont(context),
        minimumSize: const Size(0, 36),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
        // Keeps the title row low.
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      icon: Icon(icon, size: 16),
      label: Text(label),
    );
  }
}
