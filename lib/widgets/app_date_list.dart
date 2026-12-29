import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_list_view.dart';
import 'package:abpos/widgets/app_loading.dart';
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
    this.isLoading = false,
    this.skeletonCard = const SkeletonRecord(),
    this.onRefresh,
    this.hasMore = false,
    this.onLoadMore,
  });

  final List<T> items;

  /// The `created_at` text of an item.
  final String? Function(T item) dateOf;

  /// What the line says about its items, for example the count and the total.
  /// With [hasMore], some items of the last day may still be missing.
  final List<String> Function(List<T> items) describe;
  final Widget Function(T item) itemBuilder;
  final Widget empty;
  final bool byMonth;

  /// Whether [items] are not known yet.
  final bool isLoading;
  final Widget skeletonCard;
  final RefreshCallback? onRefresh;

  /// See [AppListView.hasMore].
  final bool hasMore;
  final VoidCallback? onLoadMore;

  @override
  Widget build(BuildContext context) {
    return AppListView<Object>(
      items: _group(),
      onRefresh: onRefresh,
      hasMore: hasMore,
      onLoadMore: onLoadMore,
      isLoading: isLoading,
      skeletonCard: skeletonCard,
      skeletonHeader: const Padding(
        padding: EdgeInsets.only(top: AppSpace.sm),
        child: SkeletonLine(AppText.strong, width: 100),
      ),
      empty: empty,
      itemBuilder: (item) =>
          item is _Group<T> ? _buildHeader(item) : itemBuilder(item as T),
    );
  }

  /// The items with a [_Group] before the first one of each day or month.
  List<Object> _group() {
    final rows = <Object>[];
    _Group<T>? group;
    String? day;
    DateTime? date;
    for (final item in items) {
      final text = dateOf(item) ?? '';
      // Parsing every date of a long list would block the screen.
      final itemDay = text.length > 10 ? text.substring(0, 10) : text;
      if (itemDay != day) {
        day = itemDay;
        final time = DateTime.tryParse(text);
        date = time == null
            ? null
            : DateTime(time.year, time.month, byMonth ? 1 : time.day);
      }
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
