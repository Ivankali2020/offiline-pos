import 'package:abpos/controllers/import_controller.dart';
import 'package:abpos/models/import_log.dart';
import 'package:abpos/services/share_file.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:abpos/widgets/app_details.dart';
import 'package:abpos/widgets/app_small_button.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Explains what the CSV file must look like, with a sample of it. Returns
/// true when the user wants to choose a file.
class ImportSheet extends StatelessWidget {
  const ImportSheet({super.key, required this.type});

  final ImportType type;

  static Future<bool?> show(BuildContext context, ImportType type) {
    return AppBottomSheet.show<bool>(
      context,
      title: type.key.tr,
      child: ImportSheet(type: type),
    );
  }

  Future<void> _save() async {
    try {
      final path = await Get.find<ImportController>().saveSample(type);
      Get.snackbar('sample_saved'.tr, path.split('/').last);
    } catch (error, stack) {
      debugPrint('Saving the sample file failed: $error\n$stack');
      Get.snackbar('error'.tr, 'sample_not_saved'.tr);
    }
  }

  Future<void> _share(BuildContext context) async {
    final path = await Get.find<ImportController>().createSample(type);
    if (context.mounted) {
      await shareFile(context, path, title: path.split('/').last);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rule = switch (type) {
      ImportType.products => 'import_rule_products',
      ImportType.expenses => 'import_rule_expenses',
      _ => 'import_rule_names',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(rule.tr, style: AppText.body),
        const SizedBox(height: AppSpace.xl),
        Text('csv_columns'.tr, style: AppText.detail),
        const SizedBox(height: AppSpace.sm),
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: [
            for (final column in type.columns)
              AppBadge(column, color: AppColors.muted),
          ],
        ),
        const SizedBox(height: AppSpace.xl),
        Text('sample_file'.tr, style: AppText.detail),
        const SizedBox(height: AppSpace.sm),
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: [
            AppSmallButton(
              icon: LucideIcons.download,
              label: 'download'.tr,
              onPressed: _save,
            ),
            AppSmallButton(
              icon: LucideIcons.share2,
              label: 'share'.tr,
              onPressed: () => _share(context),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.xl),
        ElevatedButton.icon(
          onPressed: () => Navigator.pop(context, true),
          icon: const Icon(LucideIcons.fileUp, size: 18),
          label: Text('choose_file'.tr),
        ),
      ],
    );
  }
}

/// How many rows of a file were imported, and why the others were not.
class ImportResult extends StatelessWidget {
  const ImportResult(this.log, {super.key});

  final ImportLog log;

  @override
  Widget build(BuildContext context) {
    final color = importColor(log);
    final problems = log.errorMessage?.trim() ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.lg,
      children: [
        Row(
          spacing: AppSpace.sm,
          children: [
            Icon(
              log.failedRows == 0
                  ? LucideIcons.circleCheck
                  : LucideIcons.circleAlert,
              size: 20,
              color: color,
            ),
            Expanded(
              child: Text(
                log.failedRows == 0
                    ? 'import_complete'.tr
                    : 'import_finished_with_issues'.tr,
                style: AppText.strong.copyWith(color: color),
              ),
            ),
          ],
        ),
        AppDetails({
          'file'.tr: log.fileName,
          'total_rows'.tr: '${log.totalRows}',
          'successful'.tr: '${log.successfulRows}',
          if (log.failedRows > 0) 'failed_skipped'.tr: '${log.failedRows}',
        }),
        if (problems.isNotEmpty) Text(problems, style: AppText.detail),
      ],
    );
  }
}

/// Green when every row was imported, red when none was.
Color importColor(ImportLog log) {
  if (log.successfulRows == 0) return AppColors.danger;
  return log.failedRows == 0 ? AppColors.success : AppColors.warning;
}
