import 'dart:async';

import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/app_loading.dart';
import 'package:abpos/widgets/app_search_field.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Search that opens inside the page header.
class AppSearch {
  const AppSearch({
    required this.hint,
    required this.onChanged,
    this.canScan = false,
    this.isPinned = false,
  });

  final String hint;
  final ValueChanged<String> onChanged;
  final bool canScan;

  /// Always open, in place of the title.
  final bool isPinned;
}

/// The frame of every page: header, body, one optional + button and one
/// optional bottom bar.
class AppPage extends StatefulWidget {
  const AppPage({
    super.key,
    required this.title,
    required this.body,
    this.summary,
    this.search,
    this.actions = const [],
    this.onAdd,
    this.bottomBar,
  });

  final String title;

  /// One short line of data under the title, usually an [AppSummary].
  final Widget? summary;
  final AppSearch? search;
  final List<Widget> actions;
  final Widget body;
  final VoidCallback? onAdd;
  final Widget? bottomBar;

  @override
  State<AppPage> createState() => _AppPageState();
}

class _AppPageState extends State<AppPage> {
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;

  @override
  void dispose() {
    // List controllers outlive the page, so do not leave them filtered. This
    // waits for the widget tree, which is locked while disposing.
    final onChanged = widget.search?.onChanged;
    if (onChanged != null && _searchController.text.isNotEmpty) {
      scheduleMicrotask(() => onChanged(''));
    }
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    if (_isSearching && _searchController.text.isNotEmpty) {
      _searchController.clear();
      widget.search?.onChanged('');
    }
    setState(() => _isSearching = !_isSearching);
  }

  @override
  Widget build(BuildContext context) {
    final canGoBack = ModalRoute.of(context)?.canPop ?? false;
    final search = widget.search;
    final isPinned = search?.isPinned ?? false;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: canGoBack
            ? IconButton(
                tooltip: 'back'.tr,
                icon: const Icon(LucideIcons.chevronLeft),
                onPressed: () => Navigator.maybePop(context),
              )
            : null,
        titleSpacing: canGoBack ? 0 : AppSpace.lg,
        title: search != null && (_isSearching || isPinned)
            ? AppSearchField(
                controller: _searchController,
                hint: search.hint,
                onChanged: search.onChanged,
                canScan: search.canScan,
                autofocus: !isPinned,
              )
            : _buildTitle(),
        actions: [
          if (search != null && !isPinned)
            IconButton(
              tooltip: search.hint,
              icon: Icon(
                _isSearching ? LucideIcons.x : LucideIcons.search,
                size: 20,
              ),
              onPressed: _toggleSearch,
            ),
          ...widget.actions,
          if (!isPinned)
            const SizedBox(width: 4)
          else if (canGoBack)
            const SizedBox(width: AppSpace.lg),
        ],
      ),
      body: widget.body,
      bottomNavigationBar: widget.bottomBar,
      floatingActionButton: widget.onAdd == null
          ? null
          : FloatingActionButton(
              // Several tabs are alive at once; a shared hero tag would clash.
              heroTag: null,
              onPressed: widget.onAdd,
              child: const Icon(LucideIcons.plus),
            ),
    );
  }

  Widget _buildTitle() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      // Burmese signs hang far below the line.
      spacing: 4,
      children: [
        Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        ?widget.summary,
      ],
    );
  }
}

/// The one-line summary in the header, for example `24 orders · 480,000 Ks`.
class AppSummary extends StatelessWidget {
  const AppSummary(this.parts, {super.key, this.isLoading = false});

  final List<String> parts;

  /// Whether the numbers are not known yet.
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return AppLoading(
      skeleton: const SkeletonLine(AppText.detail, width: 140),
      child: isLoading
          ? null
          // Amounts must never be cut off, so a long line shrinks instead.
          : FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                parts.join(' · '),
                maxLines: 1,
                style: AppText.detail,
              ),
            ),
    );
  }
}
