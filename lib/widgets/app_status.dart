import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Small coloured label for a status.
class AppBadge extends StatelessWidget {
  const AppBadge(this.label, {super.key, this.color = AppColors.primary});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: ShapeDecoration(
        color: color.withValues(alpha: 0.10),
        shape: const StadiumBorder(),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppText.badge.copyWith(color: color),
      ),
    );
  }
}

/// The status of an order, a return or a purchase.
class StatusBadge extends StatelessWidget {
  const StatusBadge(this.status, {super.key});

  final String status;

  @override
  Widget build(BuildContext context) {
    final status = this.status.trim().toLowerCase();
    if (status.isEmpty) return const SizedBox.shrink();

    return AppBadge(
      status.tr,
      color: switch (status) {
        'completed' || 'delivered' => AppColors.success,
        'cancelled' => AppColors.danger,
        _ => AppColors.warning,
      },
    );
  }
}

/// Shown in place of a list that has nothing in it.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 36, color: AppColors.muted),
            const SizedBox(height: AppSpace.md),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppText.body.copyWith(color: AppColors.muted),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: AppSpace.lg),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

/// A labelled number, for example `Gross profit / 25,000 Ks`.
class AppStat extends StatelessWidget {
  const AppStat({
    super.key,
    required this.label,
    required this.value,
    this.spacing = 0,
  });

  final String label;
  final String value;

  /// Between the label and the number.
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: spacing,
      children: [
        Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppText.detail,
        ),
        // Amounts must never be cut off, so long ones shrink instead.
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, style: AppText.title),
        ),
      ],
    );
  }
}

/// Cards with one number each.
class AppStatGrid extends StatelessWidget {
  const AppStatGrid(this.stats, {super.key});

  /// Label and value of each stat.
  final Map<String, String> stats;

  @override
  Widget build(BuildContext context) {
    return AppCardGrid(
      cards: [
        for (final MapEntry(key: label, value: value) in stats.entries)
          AppCard(
            padding: const EdgeInsets.all(AppSpace.lg),
            child: AppStat(label: label, value: value, spacing: AppSpace.sm),
          ),
      ],
    );
  }
}

/// Cards two on a row. With an odd number the first one gets a row of its own.
class AppCardGrid extends StatelessWidget {
  const AppCardGrid({super.key, required this.cards});

  final List<Widget> cards;

  @override
  Widget build(BuildContext context) {
    final firstPair = cards.length.isOdd ? 1 : 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (firstPair == 1) cards.first,
        for (var i = firstPair; i < cards.length; i += 2)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : AppSpace.sm),
            // Both cards get the height of the taller one.
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: cards[i]),
                  const SizedBox(width: AppSpace.sm),
                  Expanded(child: cards[i + 1]),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
