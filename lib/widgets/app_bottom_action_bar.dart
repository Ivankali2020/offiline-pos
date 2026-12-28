import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// The one main button of a page, with an optional amount next to it.
class AppBottomActionBar extends StatelessWidget {
  const AppBottomActionBar({
    super.key,
    required this.actionLabel,
    required this.onPressed,
    this.summaryLabel,
    this.summaryValue,
    this.actionIcon,
    this.onSummaryTap,
  });

  final String actionLabel;
  final VoidCallback? onPressed;
  final String? summaryLabel;
  final String? summaryValue;
  final IconData? actionIcon;
  final VoidCallback? onSummaryTap;

  @override
  Widget build(BuildContext context) {
    final summaryValue = this.summaryValue?.trim() ?? '';
    final button = actionIcon == null
        ? ElevatedButton(onPressed: onPressed, child: Text(actionLabel))
        : ElevatedButton.icon(
            onPressed: onPressed,
            icon: Icon(actionIcon, size: 18),
            label: Text(actionLabel),
          );

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.lg,
            vertical: AppSpace.md,
          ),
          child: Row(
            children: [
              if (summaryValue.isNotEmpty) ...[
                Expanded(
                  child: InkWell(
                    onTap: onSummaryTap,
                    child: Row(
                      children: [
                        Flexible(
                          child: AppStat(
                            label: summaryLabel ?? '',
                            value: summaryValue,
                          ),
                        ),
                        if (onSummaryTap != null) ...[
                          const SizedBox(width: AppSpace.sm),
                          const Icon(
                            LucideIcons.chevronUp,
                            size: 18,
                            color: AppColors.muted,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppSpace.md),
              ],
              Expanded(child: button),
            ],
          ),
        ),
      ),
    );
  }
}
