import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/date_range.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Header button that opens a filter sheet and shows how many are active.
class AppFilterButton extends StatelessWidget {
  const AppFilterButton({
    super.key,
    required this.count,
    required this.onPressed,
  });

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'filter'.tr,
      onPressed: onPressed,
      icon: Badge(
        isLabelVisible: count > 0,
        backgroundColor: AppColors.primary,
        label: Text('$count'),
        child: const Icon(LucideIcons.slidersHorizontal, size: 20),
      ),
    );
  }
}

/// Active filters above a list. Tapping the x removes that filter.
class AppActiveFilters extends StatelessWidget {
  const AppActiveFilters({super.key, required this.filters});

  /// Label of each active filter and how to remove it.
  final Map<String, VoidCallback> filters;

  @override
  Widget build(BuildContext context) {
    if (filters.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.lg,
        AppSpace.md,
        AppSpace.lg,
        0,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: [
            for (final MapEntry(key: label, value: onRemove) in filters.entries)
              InputChip(
                label: Text(label),
                deleteIcon: const Icon(LucideIcons.x, size: 14),
                onDeleted: onRemove,
                onPressed: onRemove,
              ),
          ],
        ),
      ),
    );
  }
}

const _presets = [
  DateRangePreset.today,
  DateRangePreset.thisWeek,
  DateRangePreset.thisMonth,
];

/// The common periods with one tap, and a calendar for any other dates.
class AppDateChips extends StatelessWidget {
  const AppDateChips({
    super.key,
    required this.range,
    required this.onChanged,
    this.hasAll = false,
    this.padding = EdgeInsets.zero,
  });

  final DateRange range;
  final ValueChanged<DateRange> onChanged;

  /// Whether the dates can also be left open.
  final bool hasAll;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final isCustom = range.isActive && !_presets.contains(range.preset);
    const calendar = Icon(LucideIcons.calendarDays, size: 18);

    final chips = [
      // First, so that the chosen dates are visible without scrolling.
      ChoiceChip(
        tooltip: 'custom_range'.tr,
        avatar: isCustom ? calendar : null,
        label: isCustom ? Text(range.label) : calendar,
        selected: isCustom,
        onSelected: (_) =>
            DateFilterSheet.show(context, initial: range, onApply: onChanged),
      ),
      if (hasAll)
        ChoiceChip(
          label: Text('all'.tr),
          selected: !range.isActive,
          onSelected: (_) => onChanged(DateRange.all),
        ),
      for (final preset in _presets)
        ChoiceChip(
          label: Text(DateRange.of(preset).label),
          selected: range.preset == preset,
          onSelected: (_) => onChanged(DateRange.of(preset)),
        ),
    ];

    return AppChipRow(padding: padding, chips: chips);
  }
}

/// Chips on one line. Scrolls when they do not fit.
class AppChipRow extends StatelessWidget {
  const AppChipRow({
    super.key,
    required this.chips,
    this.padding = EdgeInsets.zero,
  });

  final List<Widget> chips;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      padding: padding,
      child: Row(spacing: AppSpace.sm, children: chips),
    );
  }
}

/// The date filter of every page that has one.
class DateFilterSheet extends StatefulWidget {
  const DateFilterSheet({
    super.key,
    required this.initial,
    required this.onApply,
  });

  final DateRange initial;
  final ValueChanged<DateRange> onApply;

  static Future<void> show(
    BuildContext context, {
    required DateRange initial,
    required ValueChanged<DateRange> onApply,
  }) {
    return AppBottomSheet.show<void>(
      context,
      title: 'filter'.tr,
      trailing: Builder(
        builder: (context) => TextButton(
          onPressed: () {
            onApply(DateRange.all);
            Navigator.pop(context);
          },
          child: Text('reset'.tr),
        ),
      ),
      child: DateFilterSheet(initial: initial, onApply: onApply),
    );
  }

  @override
  State<DateFilterSheet> createState() => _DateFilterSheetState();
}

class _DateFilterSheetState extends State<DateFilterSheet> {
  late DateRange _range = widget.initial;

  void _apply(DateRange range) {
    widget.onApply(range);
    Navigator.pop(context);
  }

  Future<void> _pickDate({required bool isStart}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: (isStart ? _range.start : _range.end) ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;

    var start = isStart ? picked : _range.start;
    var end = isStart ? _range.end : picked;
    if (start != null && end != null && start.isAfter(end)) {
      start = picked;
      end = picked;
    }
    setState(
      () => _range = DateRange(
        start: start,
        end: end,
        preset: DateRangePreset.custom,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // One tap is enough for the common ranges.
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: [
            for (final preset in _presets)
              ChoiceChip(
                label: Text(DateRange.of(preset).label),
                selected: _range.preset == preset,
                onSelected: (_) => _apply(DateRange.of(preset)),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.lg),
        Row(
          children: [
            Expanded(
              child: _DateField(
                label: 'start_date'.tr,
                value: _range.start,
                onTap: () => _pickDate(isStart: true),
              ),
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: _DateField(
                label: 'end_date'.tr,
                value: _range.end,
                onTap: () => _pickDate(isStart: false),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.lg),
        ElevatedButton(
          onPressed: () => _apply(_range),
          child: Text('apply_filters'.tr),
        ),
      ],
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final DateTime? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          floatingLabelBehavior: FloatingLabelBehavior.always,
        ),
        child: Text(
          value == null ? 'select_date'.tr : formatDate(value!),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: value == null ? AppText.detail : AppText.body,
        ),
      ),
    );
  }
}
