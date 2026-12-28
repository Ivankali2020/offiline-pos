import 'package:abpos/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// White box with a thin border. The only card style in the app.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.md),
    this.onTap,
    this.isSelected = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  /// Marks the chosen card of a group.
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: isSelected
            ? const BorderSide(color: AppColors.primary, width: 2)
            : const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// A titled card. Set [isCollapsible] for optional content that starts closed.
class AppSection extends StatelessWidget {
  const AppSection({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
    this.isCollapsible = false,
  });

  final String title;
  final Widget child;
  final Widget? trailing;
  final bool isCollapsible;

  @override
  Widget build(BuildContext context) {
    if (isCollapsible) {
      return AppCard(
        padding: EdgeInsets.zero,
        child: ExpansionTile(
          title: Text(title, style: AppText.strong),
          shape: const Border(),
          collapsedShape: const Border(),
          // Keeps typed text when the section is closed again.
          maintainState: true,
          tilePadding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
          childrenPadding: const EdgeInsets.fromLTRB(
            AppSpace.lg,
            AppSpace.sm,
            AppSpace.lg,
            AppSpace.lg,
          ),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          children: [child],
        ),
      );
    }

    return AppCard(
      padding: const EdgeInsets.all(AppSpace.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: AppText.strong)),
              if (trailing != null)
                // A normal icon button would make the title row twice as high.
                IconButtonTheme(
                  data: IconButtonThemeData(
                    style: IconButton.styleFrom(
                      minimumSize: const Size.square(32),
                      padding: EdgeInsets.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                  child: trailing!,
                ),
            ],
          ),
          const SizedBox(height: AppSpace.lg),
          child,
        ],
      ),
    );
  }
}
