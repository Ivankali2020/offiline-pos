import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class AppLink {
  const AppLink({
    required this.label,
    this.detail,
    required this.icon,
    this.onTap,
    this.trailing,
    this.isDestructive = false,
  });

  final String label;

  /// A small line below the [label].
  final String? detail;
  final IconData icon;
  final VoidCallback? onTap;

  /// Replaces the arrow at the end of the row.
  final Widget? trailing;
  final bool isDestructive;
}

/// A titled card with one row per link.
class AppLinkGroup extends StatelessWidget {
  const AppLinkGroup({super.key, required this.title, required this.links});

  final String title;
  final List<AppLink> links;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: AppSpace.sm),
          child: Text(title, style: AppText.detail),
        ),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final (index, link) in links.indexed) ...[
                if (index > 0) const Divider(indent: 48),
                _buildRow(link),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRow(AppLink link) {
    final color = link.isDestructive ? AppColors.danger : AppColors.text;
    final onTap = link.onTap;

    return InkWell(
      // Otherwise the keyboard opens again on the way back.
      onTap: onTap == null
          ? null
          : () {
              FocusManager.instance.primaryFocus?.unfocus();
              onTap();
            },
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.lg,
          vertical: 14,
        ),
        child: Row(
          children: [
            Icon(
              link.icon,
              size: 20,
              color: link.isDestructive ? AppColors.danger : AppColors.primary,
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(link.label, style: AppText.body.copyWith(color: color)),
                  if (link.detail != null)
                    Text(
                      link.detail!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.detail,
                    ),
                ],
              ),
            ),
            if (link.trailing != null || link.onTap != null) ...[
              const SizedBox(width: AppSpace.md),
              link.trailing ??
                  const Icon(
                    LucideIcons.chevronRight,
                    size: 18,
                    color: AppColors.muted,
                  ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A row of small buttons for the most used actions.
class AppQuickActions extends StatelessWidget {
  const AppQuickActions({super.key, required this.links});

  final List<AppLink> links;

  @override
  Widget build(BuildContext context) {
    // A label may take two lines; all buttons get the same height.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, link) in links.indexed) ...[
            if (index > 0) const SizedBox(width: AppSpace.sm),
            Expanded(
              child: AppCard(
                onTap: link.onTap,
                padding: const EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: AppSpace.md,
                ),
                child: Column(
                  children: [
                    Icon(link.icon, size: 22, color: AppColors.primary),
                    const SizedBox(height: AppSpace.sm),
                    Text(
                      link.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: AppText.badge,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
