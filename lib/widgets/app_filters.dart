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

  static const _presets = {
    DateRangePreset.today: 'today',
    DateRangePreset.thisWeek: 'this_week',
    DateRangePreset.thisMonth: 'this_month',
  };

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
            for (final MapEntry(key: preset, value: label) in _presets.entries)
              ChoiceChip(
                label: Text(label.tr),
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
