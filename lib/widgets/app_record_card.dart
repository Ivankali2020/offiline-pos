import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:flutter/material.dart';

/// A card for something that was sold, bought or paid: its number and status,
/// facts about it, and the amount.
class AppRecordCard extends StatelessWidget {
  const AppRecordCard({
    super.key,
    required this.title,
    this.badge,
    required this.facts,
    required this.details,
    this.amount,
    this.amountDetail,
    this.amountDetailColor,
    this.menu = const [],
    this.onTap,
  });

  final String title;
  final Widget? badge;

  /// When it was and who it was with.
  final List<AppFact> facts;

  /// Shown next to the amount.
  final List<AppFact> details;

  /// The part with [details] and the amount is left out without one.
  final String? amount;
  final String? amountDetail;
  final Color? amountDetailColor;
  final List<AppMenuItem> menu;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final hasMenu = menu.isNotEmpty;

    return AppCard(
      onTap: onTap,
      // The menu button brings its own space.
      padding: hasMenu
          ? const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.sm, 4, AppSpace.lg)
          : const EdgeInsets.all(AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.strong,
                ),
              ),
              if (badge != null) ...[
                const SizedBox(width: AppSpace.sm),
                badge!,
              ],
              if (hasMenu) AppMenuButton(items: menu),
            ],
          ),
          if (!hasMenu) const SizedBox(height: AppSpace.md),
          Padding(
            padding: EdgeInsets.only(right: hasMenu ? AppSpace.md : 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(spacing: AppSpace.md, runSpacing: 4, children: facts),
                if (amount != null) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpace.lg),
                    child: Divider(),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          spacing: AppSpace.sm,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: details,
                        ),
                      ),
                      const SizedBox(width: AppSpace.md),
                      Column(
                        spacing: 4,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(amount!, style: AppText.title),
                          if (amountDetail != null)
                            Text(
                              amountDetail!,
                              style: AppText.detail.copyWith(
                                color: amountDetailColor,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A small icon with a short text.
class AppFact extends StatelessWidget {
  const AppFact(this.icon, this.text, {super.key});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.muted),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.detail,
          ),
        ),
      ],
    );
  }
}
