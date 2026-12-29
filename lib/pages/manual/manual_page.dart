import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/manual_markdown.dart';
import 'package:abpos/widgets/app_link_group.dart';
import 'package:abpos/widgets/app_loading.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// The chapters of the user guide, as README.md lists them.
class ManualPage extends StatefulWidget {
  const ManualPage({super.key});

  @override
  State<ManualPage> createState() => _ManualPageState();
}

class _ManualPageState extends State<ManualPage> {
  static const _icons = {
    'guide/products.md': LucideIcons.package,
    'guide/sell.md': LucideIcons.shoppingCart,
    'guide/orders.md': LucideIcons.history,
    'guide/purchases.md': LucideIcons.packagePlus,
    'guide/expenses.md': LucideIcons.receipt,
    'guide/overview.md': LucideIcons.chartColumn,
    'guide/batch-stock.md': LucideIcons.calendarClock,
    'guide/cash-register.md': LucideIcons.banknote,
    'guide/settings.md': LucideIcons.settings,
  };

  List<ManualEntry>? _entries;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final readme = await rootBundle.loadString('README.md');
    if (mounted) setState(() => _entries = parseManualContents(readme));
  }

  @override
  Widget build(BuildContext context) {
    final entries = _entries;

    return AppPage(
      title: 'user_guide'.tr,
      body: AppLoading(
        skeleton: const Padding(
          padding: EdgeInsets.all(AppSpace.lg),
          child: SkeletonRows(count: 8),
        ),
        child: entries == null
            ? null
            : ListView(
                padding: const EdgeInsets.all(AppSpace.lg),
                children: [
                  AppLinkGroup(
                    title: 'user_guide_chapters'.tr,
                    links: [
                      for (final entry in entries)
                        AppLink(
                          label: entry.title,
                          icon: _icons[entry.path] ?? LucideIcons.bookOpen,
                          onTap: () => Get.toNamed(
                            AppRoutes.manualChapter,
                            arguments: entry.path,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}
