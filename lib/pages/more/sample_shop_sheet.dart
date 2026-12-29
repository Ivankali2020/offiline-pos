import 'package:abpos/data/sample/sample_shops.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Asks for which kind of business to create sample data.
class SampleShopSheet extends StatelessWidget {
  const SampleShopSheet({super.key});

  static const _icons = {
    'guide_pharmacy': LucideIcons.pill,
    'guide_grocery': LucideIcons.shoppingBasket,
    'guide_clothes': LucideIcons.shirt,
    'guide_phones': LucideIcons.smartphone,
    'guide_cosmetics': LucideIcons.sparkles,
    'guide_hardware': LucideIcons.hammer,
  };

  /// Resolves to the tapped shop, or null when the sheet is dismissed.
  static Future<SampleShop?> show(BuildContext context) {
    return AppBottomSheet.show<SampleShop>(
      context,
      title: 'sample_choose'.tr,
      child: const SampleShopSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.sm,
      children: [
        for (final shop in SampleShop.all)
          AppListTile(
            title: shop.name.tr,
            icon: _icons[shop.name],
            onTap: () => Get.back(result: shop),
          ),
        const SizedBox(height: AppSpace.sm),
        Text(
          'sample_start_own'.trParams({
            'backup': 'backup_restore'.tr,
            'reset': 'reset_all_data'.tr,
          }),
          style: AppText.detail,
        ),
      ],
    );
  }
}
