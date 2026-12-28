import 'package:abpos/controllers/printer_controller.dart';
import 'package:abpos/controllers/settings_controller.dart';
import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/models/receipt_paper.dart';
import 'package:abpos/models/settings.dart';
import 'package:abpos/pages/settings/receipt_preview.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/services/app_refresh_service.dart';
import 'package:abpos/services/language_service.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/validators.dart';
import 'package:abpos/widgets/app_bottom_action_bar.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_link_group.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/confirm_action.dart';
import 'package:abpos/widgets/form/app_choice_cards.dart';
import 'package:abpos/widgets/form/custom_text_field.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _controller = Get.find<SettingsController>();
  final _formKey = GlobalKey<FormState>();
  final _storeName = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _receiptHeader = TextEditingController();
  final _receiptFooter = TextEditingController();
  final _paper = ReceiptPaper.mm80.obs;
  late final Worker _settingsWorker;
  bool _isSaving = false;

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
    _paper.value = settings.paper;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _isSaving = true);
    final current = _controller.settings.value;
    try {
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
          paper: _paper.value,
          receiptHeader: _receiptHeader.text.trim(),
          receiptFooter: _receiptFooter.text.trim(),
          defaultPaymentId: current?.defaultPaymentId,
          createdAt: current?.createdAt,
          updatedAt: DateTime.now().toIso8601String(),
        ),
      );
      Get.snackbar('success'.tr, 'saved_successfully'.tr);
    } catch (error, stack) {
      debugPrint('Saving the settings failed: $error\n$stack');
      Get.snackbar('error'.tr, 'save_failed'.tr);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _adjustProfit() async {
    final confirmed = await confirmAction(
      context,
      title: 'adjust_profit_title'.tr,
      message: 'adjust_profit_content'.tr,
      confirmLabel: 'adjust_profit'.tr,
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
    return AppPage(
      title: 'settings'.tr,
      bottomBar: AppBottomActionBar(
        actionLabel: 'save'.tr,
        onPressed: _isSaving ? null : _save,
      ),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteractionIfError,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpace.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.lg,
            children: [
              _buildLanguage(),
              _buildStore(),
              _buildReceipt(),
              _buildTools(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLanguage() {
    return AppSection(
      title: 'language'.tr,
      child: AppChoiceCards(
        options: LanguageService.names,
        selected: Get.locale,
        onSelected: LanguageService.change,
      ),
    );
  }

  Widget _buildStore() {
    return AppSection(
      title: 'store_info'.tr,
      child: Column(
        spacing: AppSpace.xl,
        children: [
          CustomTextField(
            controller: _storeName,
            label: 'store_name'.tr,
            isRequired: true,
            validator: requiredText,
          ),
          CustomTextField(
            controller: _phone,
            label: 'phone'.tr,
            keyboardType: TextInputType.phone,
          ),
          CustomTextField(
            controller: _address,
            label: 'address'.tr,
            maxLines: 2,
          ),
        ],
      ),
    );
  }

  Widget _buildReceipt() {
    return AppSection(
      title: 'receipt'.tr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.xl,
        children: [
          Obx(
            () => AppChoiceCards(
              label: 'paper_size'.tr,
              options: {
                for (final paper in ReceiptPaper.values)
                  paper: '${paper.width} mm',
              },
              selected: _paper.value,
              onSelected: _paper.call,
            ),
          ),
          CustomTextField(
            controller: _receiptHeader,
            label: 'receipt_header'.tr,
            maxLines: 2,
          ),
          CustomTextField(
            controller: _receiptFooter,
            label: 'receipt_footer'.tr,
            maxLines: 2,
          ),
          ReceiptPreview(
            storeName: _storeName,
            header: _receiptHeader,
            phone: _phone,
            address: _address,
            footer: _receiptFooter,
          ),
        ],
      ),
    );
  }

  Widget _buildTools() {
    return Obx(
      () => AppLinkGroup(
        title: 'system'.tr,
        links: [
          AppLink(
            label: 'receipt_printer'.tr,
            detail:
                Get.find<PrinterController>().defaultPrinter?.name ??
                'no_printers_yet'.tr,
            icon: LucideIcons.printer,
            onTap: () => Get.toNamed(AppRoutes.printers),
          ),
          AppLink(
            label: 'adjust_profit'.tr,
            icon: LucideIcons.calculator,
            onTap: _adjustProfit,
          ),
        ],
      ),
    );
  }
}
