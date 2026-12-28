import 'package:abpos/controllers/import_controller.dart';
import 'package:abpos/models/import_log.dart';
import 'package:abpos/pages/settings/import_sheet.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:abpos/widgets/app_busy.dart';
import 'package:abpos/widgets/app_link_group.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Adds many records at once from a CSV file.
class ImportPage extends StatefulWidget {
  const ImportPage({super.key});

  @override
  State<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends State<ImportPage> {
  final _controller = Get.put(ImportController());

  Future<void> _import(ImportType type) async {
    final wantsFile = await ImportSheet.show(context, type);
    if (wantsFile != true) return;

    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['csv'],
      );
      final path = file?.path?.trim() ?? '';
      if (path.isEmpty) return;

      final log = await _controller.importFile(type, path);
      if (mounted) _showResult(log);
    } catch (error, stack) {
      debugPrint('Importing ${type.key} failed: $error\n$stack');
      Get.snackbar('import_failed'.tr, 'check_csv_file'.tr);
    }
  }

  void _showResult(ImportLog log) {
    AppBottomSheet.show<void>(
      context,
      title: log.importType.tr,
      child: ImportResult(log),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final history = _controller.history;

      return AppPage(
        title: 'import_data'.tr,
        body: AppBusy(
          isBusy: _controller.isBusy.value,
          child: ListView(
            padding: const EdgeInsets.all(AppSpace.lg),
            children: [
              AppLinkGroup(
                title: 'choose_import'.tr,
                links: [
                  for (final type in ImportType.values)
                    AppLink(
                      label: type.key.tr,
                      icon: _iconOf(type.key),
                      onTap: () => _import(type),
                    ),
                ],
              ),
              if (history.isNotEmpty) ...[
                const SizedBox(height: AppSpace.lg),
                AppLinkGroup(
                  title: 'import_history'.tr,
                  links: [
                    for (final log in history)
                      AppLink(
                        label: log.importType.tr,
                        detail: formatDateTime(log.completedAt),
                        icon: _iconOf(log.importType),
                        trailing: AppBadge(
                          '${log.successfulRows}/${log.totalRows}',
                          color: importColor(log),
                        ),
                        onTap: () => _showResult(log),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      );
    });
  }

  static IconData _iconOf(String type) => switch (type) {
    'products' => LucideIcons.package,
    'categories' => LucideIcons.layers,
    'brands' => LucideIcons.tag,
    'expense_categories' => LucideIcons.folder,
    'expenses' => LucideIcons.receipt,
    _ => LucideIcons.fileText,
  };
}
