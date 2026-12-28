import 'package:abpos/controllers/settings_controller.dart';
import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/models/settings.dart';
import 'package:abpos/services/app_refresh_service.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/app_bottom_action_bar.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_link_group.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/form/custom_text_field.dart';
import 'package:abpos/widgets/form/form_action_buttons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  static const _languages = {
    'English': Locale('en', 'US'),
    'မြန်မာ': Locale('my', 'MM'),
  };

  final _controller = Get.find<SettingsController>();
  final _formKey = GlobalKey<FormState>();
  final _storeName = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _receiptHeader = TextEditingController();
  final _receiptFooter = TextEditingController();
  late final Worker _settingsWorker;

  @override
  void initState() {
    super.initState();
    _fillForm(_controller.settings.value);
    _settingsWorker = ever<Settings?>(_controller.settings, _fillForm);
  }

  @override
  void dispose() {
    _settingsWorker.dispose();
    _storeName.dispose();
    _phone.dispose();
    _address.dispose();
    _receiptHeader.dispose();
    _receiptFooter.dispose();
    super.dispose();
  }

  void _fillForm(Settings? settings) {
    if (settings == null) return;
    _storeName.text = settings.storeName ?? '';
    _phone.text = settings.receiptPhone ?? '';
    _address.text = settings.receiptAddress ?? '';
    _receiptHeader.text = settings.receiptHeader ?? '';
    _receiptFooter.text = settings.receiptFooter ?? '';
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final current = _controller.settings.value;
    await _controller.saveSettings(
      Settings(
        id: current?.id,
        sellerId: current?.sellerId ?? 1,
        storeName: _storeName.text.trim(),
        receiptPhone: _phone.text.trim(),
        receiptAddress: _address.text.trim(),
        currencyCode: current?.currencyCode ?? 'MMK',
        currencySymbol: current?.currencySymbol ?? 'Ks',
        taxRate: current?.taxRate ?? 0,
        receiptHeader: _receiptHeader.text.trim(),
        receiptFooter: _receiptFooter.text.trim(),
        defaultPaymentId: current?.defaultPaymentId,
        createdAt: current?.createdAt,
        updatedAt: DateTime.now().toIso8601String(),
      ),
    );
    Get.snackbar('success'.tr, 'saved_successfully'.tr);
  }

  void _chooseLanguage() {
    AppBottomSheet.show<void>(
      context,
      title: 'language'.tr,
      child: Column(
        children: [
          for (final MapEntry(key: name, value: locale) in _languages.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.sm),
              child: AppListTile(
                title: name,
                badge: locale.languageCode == Get.locale?.languageCode
                    ? const Icon(LucideIcons.check, color: AppColors.primary)
                    : null,
                onTap: () {
                  Get.back<void>();
                  Get.updateLocale(locale);
                },
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _adjustProfit() async {
    final confirmed = await AppBottomSheet.show<bool>(
      context,
      title: 'adjust_profit_title'.tr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('adjust_profit_content'.tr),
          const SizedBox(height: AppSpace.lg),
          FormActionButtons(
            confirmLabel: 'adjust_profit'.tr,
            onConfirm: () => Get.back(result: true),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final updated = await DBProvider.instance.fixProfitColumn();
    await AppRefreshService.refreshAll();
    Get.snackbar(
      'adjust_profit_complete'.tr,
      'adjust_profit_success'.trParams({'count': '$updated'}),
    );
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: AppSpace.lg);

    return AppPage(
      title: 'settings'.tr,
      bottomBar: AppBottomActionBar(actionLabel: 'save'.tr, onPressed: _save),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpace.lg),
          children: [
            AppSection(
              title: 'store_info'.tr,
              child: Column(
                children: [
                  CustomTextField(
                    controller: _storeName,
                    label: 'store_name'.tr,
                    isRequired: true,
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'required_field'.tr
                        : null,
                  ),
                  gap,
                  CustomTextField(
                    controller: _phone,
                    label: 'receipt_phone'.tr,
                    keyboardType: TextInputType.phone,
                  ),
                  gap,
                  CustomTextField(
                    controller: _address,
                    label: 'receipt_address'.tr,
                    maxLines: 2,
                  ),
                ],
              ),
            ),
            gap,
            AppSection(
              title: 'receipt'.tr,
              child: Column(
                children: [
                  CustomTextField(
                    controller: _receiptHeader,
                    label: 'receipt_header'.tr,
                    maxLines: 2,
                  ),
                  gap,
                  CustomTextField(
                    controller: _receiptFooter,
                    label: 'receipt_footer'.tr,
                    maxLines: 2,
                  ),
                ],
              ),
            ),
            gap,
            AppLinkGroup(
              title: 'system'.tr,
              links: [
                AppLink(
                  label: 'language'.tr,
                  icon: LucideIcons.languages,
                  onTap: _chooseLanguage,
                ),
                AppLink(
                  label: 'adjust_profit'.tr,
                  icon: LucideIcons.calculator,
                  onTap: _adjustProfit,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
