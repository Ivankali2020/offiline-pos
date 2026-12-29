import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:abpos/widgets/color_dot.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Colours to choose from. Tapping one closes the sheet and returns it.
class ColorPickerSheet extends StatelessWidget {
  const ColorPickerSheet({super.key, this.selected});

  static const _colors = [
    Color(0xFFFFFFFF),
    Color(0xFF111827),
    Color(0xFF6B7280),
    Color(0xFF92400E),
    Color(0xFFEF4444),
    Color(0xFFF97316),
    Color(0xFFF59E0B),
    Color(0xFFEAB308),
    Color(0xFF84CC16),
    Color(0xFF22C55E),
    Color(0xFF14B8A6),
    Color(0xFF06B6D4),
    Color(0xFF3B82F6),
    Color(0xFF6366F1),
    Color(0xFF8B5CF6),
    Color(0xFFA855F7),
    Color(0xFFEC4899),
    Color(0xFFF43F5E),
  ];

  final Color? selected;

  static Future<Color?> show(
    BuildContext context, {
    required String title,
    Color? selected,
  }) {
    return AppBottomSheet.show<Color>(
      context,
      title: title,
      child: ColorPickerSheet(selected: selected),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpace.md,
      runSpacing: AppSpace.md,
      children: [
        for (final color in _colors)
          InkWell(
            customBorder: const CircleBorder(),
            onTap: () => Navigator.pop(context, color),
            child: ColorDot(
              color,
              size: 48,
              child: color == selected
                  ? Icon(
                      LucideIcons.check,
                      size: 20,
                      color: color.computeLuminance() > 0.5
                          ? AppColors.text
                          : AppColors.surface,
                    )
                  : null,
            ),
          ),
      ],
    );
  }
}
