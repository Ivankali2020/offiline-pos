import 'package:abpos/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// The list of a list page. Shows [empty] when there is nothing in it.
class AppListView<T> extends StatelessWidget {
  const AppListView({
    super.key,
    required this.items,
    required this.itemBuilder,
    required this.empty,
    this.onRefresh,
  });

  final List<T> items;
  final Widget Function(T item) itemBuilder;
  final Widget empty;
  final RefreshCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return empty;

    final list = ListView.separated(
      // Room for the + button under the last row.
      padding: const EdgeInsets.fromLTRB(
        AppSpace.lg,
        AppSpace.lg,
        AppSpace.lg,
        88,
      ),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpace.md),
      itemBuilder: (_, index) => itemBuilder(items[index]),
    );

    final onRefresh = this.onRefresh;
    if (onRefresh == null) return list;
    return RefreshIndicator(onRefresh: onRefresh, child: list);
  }
}
