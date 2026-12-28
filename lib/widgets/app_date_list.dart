import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_list_view.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// An [AppListView] with a line above each day, or above each month.
/// [items] must be sorted by date.
class AppDateList<T extends Object> extends StatelessWidget {
  const AppDateList({
    super.key,
    required this.items,
    required this.dateOf,
    required this.describe,
    required this.itemBuilder,
    required this.empty,
    this.byMonth = false,
    this.onRefresh,
  });

  final List<T> items;

  /// The `created_at` text of an item.
  final String? Function(T item) dateOf;

  /// What the line says about its items, for example the count and the total.
  final List<String> Function(List<T> items) describe;
  final Widget Function(T item) itemBuilder;
  final Widget empty;
  final bool byMonth;
  final RefreshCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    return AppListView<Object>(
      items: _group(),
      onRefresh: onRefresh,
      empty: empty,
      itemBuilder: (item) =>
          item is _Group<T> ? _buildHeader(item) : itemBuilder(item as T),
    );
  }

  /// The items with a [_Group] before the first one of each day or month.
  List<Object> _group() {
    final rows = <Object>[];
    _Group<T>? group;
    for (final item in items) {
      final time = DateTime.tryParse(dateOf(item) ?? '');
      final date = time == null
          ? null
          : DateTime(time.year, time.month, byMonth ? 1 : time.day);
      if (group == null || group.date != date) {
        rows.add(group = _Group(date));
      }
      group.items.add(item);
      rows.add(item);
    }
    return rows;
  }

  Widget _buildHeader(_Group<T> group) {
    final date = group.date;
    final title = date == null
        ? 'unknown_date'.tr
        : byMonth
        ? formatMonth(date)
        : formatDay(date);

    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.sm),
      child: Row(
        children: [
          Text(title, style: AppText.strong),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Text(
              describe(group.items).join(' · '),
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.detail,
            ),
          ),
        ],
      ),
    );
  }
}

class _Group<T> {
  _Group(this.date);

  final DateTime? date;
  final List<T> items = [];
}
