import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class AppMenuItem {
  const AppMenuItem({
    required this.label,
    required this.icon,
    required this.onTap,
    this.isDestructive = false,
  });

  AppMenuItem.edit(this.onTap)
    : label = 'edit'.tr,
      icon = LucideIcons.pencil,
      isDestructive = false;

  AppMenuItem.delete(this.onTap)
    : label = 'delete'.tr,
      icon = LucideIcons.trash2,
      isDestructive = true;

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool isDestructive;
}

/// The ⋮ button of a card.
class AppMenuButton extends StatelessWidget {
  const AppMenuButton({super.key, required this.items});

  final List<AppMenuItem> items;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<AppMenuItem>(
      icon: const Icon(
        LucideIcons.ellipsisVertical,
        size: 18,
        color: AppColors.muted,
      ),
      onSelected: (item) => item.onTap(),
      itemBuilder: (context) => [
        for (final item in items)
          PopupMenuItem(
            value: item,
            child: Row(
              children: [
                Icon(
                  item.icon,
                  size: 18,
                  color: item.isDestructive ? AppColors.danger : AppColors.text,
                ),
                const SizedBox(width: AppSpace.md),
                Text(
                  item.label,
                  style: item.isDestructive
                      ? AppText.body.copyWith(color: AppColors.danger)
                      : AppText.body,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// One row of a list page.
class AppListTile extends StatelessWidget {
  const AppListTile({
    super.key,
    required this.title,
    this.detail,
    this.icon,
    this.value,
    this.badge,
    this.onTap,
    this.menu = const [],
  });

  final String title;
  final String? detail;
  final IconData? icon;

  /// Right-aligned text, usually an amount.
  final String? value;
  final Widget? badge;
  final VoidCallback? onTap;
  final List<AppMenuItem> menu;

  @override
  Widget build(BuildContext context) {
    final detail = this.detail?.trim() ?? '';

    return AppCard(
      onTap: onTap,
      // The menu button brings its own space.
      padding: menu.isEmpty
          ? const EdgeInsets.symmetric(
              horizontal: AppSpace.lg,
              vertical: AppSpace.md,
            )
          : const EdgeInsets.fromLTRB(AppSpace.lg, 4, 4, 4),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 20, color: AppColors.primary),
            const SizedBox(width: AppSpace.md),
          ],
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.strong,
                ),
                if (detail.isNotEmpty)
                  Text(
                    detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.detail,
                  ),
              ],
            ),
          ),
          if (value != null || badge != null) ...[
            const SizedBox(width: AppSpace.md),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (value != null) Text(value!, style: AppText.strong),
                ?badge,
              ],
            ),
          ],
          if (menu.isNotEmpty) AppMenuButton(items: menu),
        ],
      ),
    );
  }
}
