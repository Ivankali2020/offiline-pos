import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:flutter/material.dart';

/// A choice between two or three options, as cards next to each other.
class AppChoiceCards<T> extends StatelessWidget {
  const AppChoiceCards({
    super.key,
    this.label,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final String? label;

  /// The name of each option.
  final Map<T, String> options;
  final T? selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.sm,
      children: [
        if (label != null) Text(label!, style: AppText.detail),
        Row(
          spacing: AppSpace.md,
          children: [
            for (final MapEntry(key: option, value: name) in options.entries)
              Expanded(
                child: AppCard(
                  isSelected: option == selected,
                  onTap: () => onSelected(option),
                  child: Text(
                    name,
                    textAlign: TextAlign.center,
                    style: AppText.strong,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
