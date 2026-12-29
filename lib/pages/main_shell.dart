import 'package:abpos/controllers/order_controller.dart';
import 'package:abpos/controllers/product_controller.dart';
import 'package:abpos/controllers/update_controller.dart';
import 'package:abpos/pages/cart/sell_page.dart';
import 'package:abpos/pages/dashboard/dashboard_page.dart';
import 'package:abpos/pages/more/more_page.dart';
import 'package:abpos/pages/order/order_history_page.dart';
import 'package:abpos/pages/product/product_list_page.dart';
import 'package:abpos/pages/settings/update_page.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// The first screen: the main pages as tabs, with a bar at the bottom on
/// phones and a rail at the side on wide screens.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const _wideWidth = 720.0;

  static const _sellIndex = 1;
  static const _productsIndex = 2;
  static const _ordersIndex = 3;

  late final _tabs = <({String label, IconData icon, Widget page})>[
    (
      label: 'tab_home',
      icon: LucideIcons.house,
      page: DashboardPage(
        onNewSale: () => _select(_sellIndex),
        onOpenOrders: (range) {
          Get.find<OrderController>().dateRange.value = range;
          _selectFresh(_ordersIndex);
        },
        onOpenOutOfStock: () {
          Get.find<ProductController>()
            ..resetFilters()
            ..stockFilter.value = StockFilter.out;
          _selectFresh(_productsIndex);
        },
      ),
    ),
    (label: 'tab_sell', icon: LucideIcons.shoppingCart, page: const SellPage()),
    (
      label: 'tab_products',
      icon: LucideIcons.package,
      page: const ProductListPage(),
    ),
    (
      label: 'tab_orders',
      icon: LucideIcons.history,
      page: const OrderHistoryPage(),
    ),
    (
      label: 'tab_more',
      icon: LucideIcons.menu,
      page: MorePage(onOpenHome: () => _select(0)),
    ),
  ];

  int _index = 0;

  /// Tabs are built when first opened and then keep their state.
  final Set<int> _opened = {0};

  /// How often each tab was rebuilt from scratch.
  final Map<int, int> _rebuilds = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => offerPendingUpdate(context),
    );
  }

  void _select(int index) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _index = index;
      _opened.add(index);
    });
  }

  /// Opens a tab without an old search or scroll position.
  void _selectFresh(int index) {
    _rebuilds.update(index, (count) => count + 1, ifAbsent: () => 1);
    _select(index);
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= _wideWidth;
    final pages = IndexedStack(
      index: _index,
      children: [
        for (final (index, tab) in _tabs.indexed)
          KeyedSubtree(
            key: ValueKey((index, _rebuilds[index])),
            child: _opened.contains(index) ? tab.page : const SizedBox.shrink(),
          ),
      ],
    );

    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _select(0);
      },
      child: Scaffold(
        body: isWide
            ? Row(
                children: [
                  SafeArea(right: false, child: _buildRail()),
                  const VerticalDivider(width: 1),
                  Expanded(child: pages),
                ],
              )
            : pages,
        bottomNavigationBar: isWide ? null : _buildBar(),
      ),
    );
  }

  Widget _buildBar() {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        destinations: [
          for (final (index, tab) in _tabs.indexed)
            NavigationDestination(icon: _buildIcon(index), label: tab.label.tr),
        ],
      ),
    );
  }

  Widget _buildRail() {
    return NavigationRail(
      selectedIndex: _index,
      onDestinationSelected: _select,
      labelType: NavigationRailLabelType.all,
      destinations: [
        for (final (index, tab) in _tabs.indexed)
          NavigationRailDestination(
            icon: _buildIcon(index),
            label: Text(tab.label.tr),
          ),
      ],
    );
  }

  Widget _buildIcon(int index) {
    final icon = Icon(_tabs[index].icon);
    if (index != _tabs.length - 1) return icon;

    final updates = Get.find<UpdateController>();
    return Obx(
      () => Badge(isLabelVisible: updates.hasUpdate, smallSize: 8, child: icon),
    );
  }
}
