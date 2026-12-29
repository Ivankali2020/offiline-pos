import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/app_loading.dart';
import 'package:flutter/material.dart';

/// The list of a list page. Shows [empty] when there is nothing in it, and grey
/// cards while it loads.
class AppListView<T> extends StatelessWidget {
  const AppListView({
    super.key,
    required this.items,
    required this.itemBuilder,
    required this.empty,
    this.isLoading = false,
    this.skeletonCard = const SkeletonTile(),
    this.skeletonHeader,
    this.onRefresh,
    this.hasMore = false,
    this.onLoadMore,
  });

  final List<T> items;
  final Widget Function(T item) itemBuilder;
  final Widget empty;

  /// Whether [items] are not known yet.
  final bool isLoading;

  /// Shown a few times while loading, below [skeletonHeader].
  final Widget skeletonCard;
  final Widget? skeletonHeader;
  final RefreshCallback? onRefresh;

  /// Whether more items follow. Then a grey card is at the end, and [onLoadMore]
  /// is called, maybe several times, when the user comes near it.
  final bool hasMore;
  final VoidCallback? onLoadMore;

  /// How many items before the end the next ones start to load.
  static const _loadAhead = 15;

  @override
  Widget build(BuildContext context) {
    return AppLoading(
      skeleton: _buildSkeleton(),
      child: isLoading
          ? null
          : items.isEmpty
          ? empty
          : _buildItems(),
    );
  }

  Widget _buildItems() {
    final list = _buildList(
      count: items.length + (hasMore ? 1 : 0),
      itemBuilder: (index) {
        if (hasMore && index >= items.length - _loadAhead) onLoadMore?.call();
        return index < items.length
            ? itemBuilder(items[index])
            : AppLoading(skeleton: skeletonCard, child: null);
      },
    );

    final onRefresh = this.onRefresh;
    if (onRefresh == null) return list;
    return RefreshIndicator(onRefresh: onRefresh, child: list);
  }

  Widget _buildSkeleton() {
    final rows = [?skeletonHeader, for (var i = 0; i < 10; i++) skeletonCard];
    return _buildList(
      count: rows.length,
      itemBuilder: (index) => rows[index],
      physics: const NeverScrollableScrollPhysics(),
    );
  }

  Widget _buildList({
    required int count,
    required Widget Function(int index) itemBuilder,
    ScrollPhysics? physics,
  }) {
    return ListView.separated(
      physics: physics,
      // Room for the + button under the last row.
      padding: const EdgeInsets.fromLTRB(
        AppSpace.lg,
        AppSpace.lg,
        AppSpace.lg,
        88,
      ),
      itemCount: count,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpace.md),
      itemBuilder: (_, index) => itemBuilder(index),
    );
  }
}
