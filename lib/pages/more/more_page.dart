import 'package:abpos/controllers/sample_data_controller.dart';
import 'package:abpos/controllers/settings_controller.dart';
import 'package:abpos/controllers/update_controller.dart';
import 'package:abpos/data/sample/sample_data_service.dart';
import 'package:abpos/pages/more/developer_credit.dart';
import 'package:abpos/pages/more/sample_shop_sheet.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/app_busy.dart';
import 'package:abpos/widgets/app_link_group.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:abpos/widgets/confirm_action.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Links to every page that has no tab of its own.
class MorePage extends StatelessWidget {
  const MorePage({super.key, required this.onOpenHome});

  final VoidCallback onOpenHome;

  @override
  Widget build(BuildContext context) {
    final settings = Get.find<SettingsController>();
    final updates = Get.find<UpdateController>();
    final samples = Get.put(SampleDataController());
    final groups = [
      AppLinkGroup(
        title: 'catalog'.tr,
        links: [
          _link('brands', LucideIcons.tag, AppRoutes.brands),
          _link('categories', LucideIcons.layers, AppRoutes.categories),
          _link('attributes', LucideIcons.listTree, AppRoutes.attributes),
          _link('units', LucideIcons.ruler, AppRoutes.units),
        ],
      ),
      AppLinkGroup(
        title: 'purchasing'.tr,
        links: [
          _link('purchases', LucideIcons.packagePlus, AppRoutes.purchases),
          _link('suppliers', LucideIcons.truck, AppRoutes.suppliers),
        ],
      ),
      Obx(
        () => AppLinkGroup(
          title: 'finance'.tr,
          links: [
            if (settings.usesCashRegister)
              _link(
                'cash_register',
                LucideIcons.banknote,
                AppRoutes.cashRegister,
              ),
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
      ),
      Obx(
        () => AppLinkGroup(
          title: 'system'.tr,
          links: [
            _link('user_guide', LucideIcons.bookOpen, AppRoutes.manual),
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
              onTap: () => Get.toNamed(AppRoutes.update),
              trailing: _buildUpdateStatus(updates),
            ),
            if (samples.isOffered)
              AppLink(
                label: 'sample_try'.tr,
                icon: LucideIcons.store,
                onTap: () => _trySample(context, samples),
              ),
          ],
        ),
      ),
      const DeveloperCredit(),
    ];

    return AppPage(
      title: 'tab_more'.tr,
      body: Obx(
        () => AppBusy(
          isBusy: samples.isBusy.value,
          child: ListView.separated(
            padding: const EdgeInsets.all(AppSpace.lg),
            itemCount: groups.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpace.lg),
            itemBuilder: (_, index) => groups[index],
          ),
        ),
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
    if (updates.hasUpdate) return AppBadge('new'.tr);
    return Text('v${updates.currentVersion.value}', style: AppText.detail);
  }

  Future<void> _trySample(
    BuildContext context,
    SampleDataController samples,
  ) async {
    final shop = await SampleShopSheet.show(context);
    if (shop == null || !context.mounted) return;

    var replaceAll = false;
    if (samples.canReplace && !await samples.isShopEmpty()) {
      if (!context.mounted) return;
      final confirmed = await confirmAction(
        context,
        title: 'sample_replace_title'.tr,
        message: 'sample_replace_warning'.tr,
        confirmLabel: 'sample_replace'.tr,
        isDestructive: true,
      );
      if (confirmed != true) return;
      replaceAll = true;
    }

    try {
      await samples.create(shop, replaceAll: replaceAll);
      onOpenHome();
      Get.snackbar('sample_ready'.tr, 'sample_ready_text'.tr);
    } on ShopNotEmptyException {
      Get.snackbar('sample_not_empty'.tr, 'sample_not_empty_text'.tr);
    } catch (error, stack) {
      debugPrint('Creating the sample data failed: $error\n$stack');
      Get.snackbar(
        'sample_failed'.tr,
        'sample_failed_text'.trParams({
          'backup': 'backup_restore'.tr,
          'reset': 'reset_all_data'.tr,
        }),
      );
    }
  }
}
