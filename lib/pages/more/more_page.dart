import 'package:abpos/controllers/update_controller.dart';
import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/services/app_refresh_service.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:abpos/widgets/app_link_group.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:abpos/widgets/form/form_action_buttons.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Links to every page that has no tab of its own.
class MorePage extends StatelessWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context) {
    final updates = Get.find<UpdateController>();
    final groups = [
      AppLinkGroup(
        title: 'catalog'.tr,
        links: [
          _link('brands', LucideIcons.tag, AppRoutes.brands),
          _link('categories', LucideIcons.layers, AppRoutes.categories),
          _link('attributes', LucideIcons.listTree, AppRoutes.attributes),
        ],
      ),
      AppLinkGroup(
        title: 'purchasing'.tr,
        links: [
          _link('purchases', LucideIcons.packagePlus, AppRoutes.purchases),
          _link('suppliers', LucideIcons.truck, AppRoutes.suppliers),
        ],
      ),
      AppLinkGroup(
        title: 'finance'.tr,
        links: [
          _link('overview', LucideIcons.chartColumn, AppRoutes.overview),
          _link(
            'order_products',
            LucideIcons.shoppingBag,
            AppRoutes.orderProducts,
          ),
          _link('order_returns', LucideIcons.undo2, AppRoutes.orderReturns),
          _link('expenses', LucideIcons.receipt, AppRoutes.expenses),
          _link(
            'expense_categories',
            LucideIcons.folder,
            AppRoutes.expenseCategories,
          ),
          _link('payments', LucideIcons.wallet, AppRoutes.payments),
        ],
      ),
      Obx(
        () => AppLinkGroup(
          title: 'system'.tr,
          links: [
            _link('settings', LucideIcons.settings, AppRoutes.settings),
            _link('printers', LucideIcons.printer, AppRoutes.printers),
            _link(
              'backup_restore',
              LucideIcons.databaseBackup,
              AppRoutes.backup,
            ),
            _link('import_data', LucideIcons.fileUp, AppRoutes.csvImport),
            AppLink(
              label: 'check_for_update'.tr,
              icon: LucideIcons.download,
              onTap: () => _checkForUpdate(updates),
              trailing: _buildUpdateStatus(updates),
            ),
            // Deletes everything, so it must never reach a shop.
            if (kDebugMode)
              AppLink(
                label: 'test_seed'.tr,
                icon: LucideIcons.database,
                isDestructive: true,
                onTap: () => _confirmTestSeed(context),
              ),
          ],
        ),
      ),
    ];

    return AppPage(
      title: 'tab_more'.tr,
      body: ListView.separated(
        padding: const EdgeInsets.all(AppSpace.lg),
        itemCount: groups.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpace.lg),
        itemBuilder: (_, index) => groups[index],
      ),
    );
  }

  static AppLink _link(String label, IconData icon, String route) {
    return AppLink(
      label: label.tr,
      icon: icon,
      onTap: () => Get.toNamed(route),
    );
  }

  static Widget _buildUpdateStatus(UpdateController updates) {
    if (updates.isChecking.value) {
      return const SizedBox.square(
        dimension: 18,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }
    if (updates.updateAvailable.value) return AppBadge('new'.tr);
    return Text('v${updates.currentVersion.value}', style: AppText.detail);
  }

  static Future<void> _checkForUpdate(UpdateController updates) async {
    if (updates.isChecking.value) return;
    if (!updates.updateAvailable.value) await updates.checkForUpdate();
    updates.showUpdateDialog();
  }

  static Future<void> _confirmTestSeed(BuildContext context) async {
    final confirmed = await AppBottomSheet.show<bool>(
      context,
      title: 'reset_seed_title'.tr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('reset_seed_content'.tr),
          const SizedBox(height: AppSpace.lg),
          FormActionButtons(
            confirmLabel: 'reset'.tr,
            isDestructive: true,
            onConfirm: () => Get.back(result: true),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await DBProvider.instance.resetAndSeedDatabase();
    await AppRefreshService.refreshAll();
    Get.snackbar('test_seed_complete'.tr, 'test_seed_success'.tr);
  }
}
