import 'package:abpos/controllers/printer_controller.dart';
import 'package:abpos/models/printer.dart';
import 'package:abpos/models/printer_address.dart';
import 'package:abpos/pages/manage/printer_form.dart';
import 'package:abpos/services/receipt_builder.dart';
import 'package:abpos/services/receipt_print_service.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:abpos/widgets/app_list_view.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_small_button.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:abpos/widgets/confirm_delete.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// The receipt printers. Receipts go to the default one.
class PrinterPage extends StatelessWidget {
  const PrinterPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<PrinterController>();

    return AppPage(
      title: 'printers'.tr,
      search: AppSearch(
        hint: 'search_printers'.tr,
        onChanged: (value) => controller.searchQuery.value = value,
      ),
      onAdd: () => PrinterForm.show(context),
      body: Obx(
        () => AppListView(
          items: controller.filteredPrinters.toList(),
          isLoading: controller.isLoading.value,
          onRefresh: controller.loadPrinters,
          empty: AppEmptyState(
            icon: LucideIcons.printer,
            message: controller.printers.isEmpty
                ? 'no_printers_yet'.tr
                : 'no_printers_found'.tr,
          ),
          itemBuilder: (printer) =>
              _PrinterCard(key: ValueKey(printer.id), printer: printer),
        ),
      ),
    );
  }
}

class _PrinterCard extends StatefulWidget {
  const _PrinterCard({super.key, required this.printer});

  final Printer printer;

  @override
  State<_PrinterCard> createState() => _PrinterCardState();
}

class _PrinterCardState extends State<_PrinterCard> {
  bool _isPrinting = false;

  Future<void> _testPrint() async {
    setState(() => _isPrinting = true);
    try {
      await printReceipt(buildTestReceipt(), printer: widget.printer);
    } finally {
      if (mounted) setState(() => _isPrinting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<PrinterController>();
    final printer = widget.printer;
    void edit() => PrinterForm.show(context, printer: printer);

    return AppCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.lg,
        AppSpace.md,
        4,
        AppSpace.lg,
      ),
      onTap: edit,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.md,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpace.sm,
                  children: [
                    Text(printer.name, style: AppText.strong),
                    Text(switch (PrinterAddress.tryParse(printer.address)) {
                      BluetoothAddress(:final mac) =>
                        '${'bluetooth'.tr} · $mac',
                      _ => textOr(printer.address, 'not_provided'.tr),
                    }, style: AppText.detail),
                  ],
                ),
              ),
              if (printer.isDefault) AppBadge('default'.tr),
              AppMenuButton(
                items: [
                  AppMenuItem.edit(edit),
                  if (!printer.isDefault)
                    AppMenuItem(
                      label: 'set_as_default'.tr,
                      icon: LucideIcons.circleCheck,
                      onTap: () => controller.setDefault(printer.id!),
                    ),
                  AppMenuItem.delete(
                    () => confirmDelete(
                      context,
                      title: 'delete_printer'.tr,
                      name: printer.name,
                      onConfirm: () => controller.deletePrinter(printer.id!),
                    ),
                  ),
                ],
              ),
            ],
          ),
          AppSmallButton(
            icon: LucideIcons.printer,
            label: _isPrinting ? 'printing'.tr : 'test_print'.tr,
            onPressed: _isPrinting ? null : _testPrint,
          ),
        ],
      ),
    );
  }
}
