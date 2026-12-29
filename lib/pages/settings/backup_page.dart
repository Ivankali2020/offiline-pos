import 'package:abpos/controllers/backup_controller.dart';
import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/models/backup_file.dart';
import 'package:abpos/services/share_file.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_bottom_action_bar.dart';
import 'package:abpos/widgets/app_busy.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_link_group.dart';
import 'package:abpos/widgets/app_loading.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/confirm_action.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Saves all data to a file, brings it back, or deletes it.
class BackupPage extends StatefulWidget {
  const BackupPage({super.key});

  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  final _controller = Get.put(BackupController());

  Future<void> _backUp() async {
    try {
      final path = await _controller.exportBackup();
      if (mounted) await _share(path);
      Get.snackbar('backup_exported'.tr, 'backup_file_created_success'.tr);
    } catch (error, stack) {
      debugPrint('The backup failed: $error\n$stack');
      Get.snackbar('export_failed'.tr, 'please_try_again'.tr);
    }
  }

  Future<void> _share(String path) =>
      shareFile(context, path, title: 'AB POS backup');

  Future<void> _restore() async {
    final confirmed = await confirmAction(
      context,
      title: 'restore_backup'.tr,
      message: 'import_backup_warning'.tr,
      confirmLabel: 'choose_file'.tr,
      isDestructive: true,
    );
    if (confirmed != true) return;

    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['db'],
      );
      final path = file?.path?.trim() ?? '';
      if (path.isEmpty) return;

      await _controller.importBackup(path);
      Get.snackbar('backup_imported'.tr, 'local_data_restored_success'.tr);
    } on InvalidBackupException catch (error) {
      debugPrint('$error');
      Get.snackbar('import_failed'.tr, 'not_a_backup'.tr);
    } catch (error, stack) {
      debugPrint('Restoring the backup failed: $error\n$stack');
      Get.snackbar('import_failed'.tr, 'please_try_again'.tr);
    }
  }

  Future<void> _reset() async {
    final confirmed = await confirmAction(
      context,
      title: 'reset_all_data'.tr,
      message: 'reset_all_data_warning'.tr,
      confirmLabel: 'delete'.tr,
      isDestructive: true,
    );
    if (confirmed != true) return;

    try {
      await _controller.resetAllData();
      Get.snackbar('reset_complete'.tr, 'app_data_reset_success'.tr);
    } catch (error, stack) {
      debugPrint('Deleting all data failed: $error\n$stack');
      Get.snackbar('reset_failed'.tr, 'please_try_again'.tr);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isBusy = _controller.isBusy.value;
      final backups = _controller.backups;
      final restores = _controller.restores;

      return AppPage(
        title: 'backup_restore'.tr,
        bottomBar: AppBottomActionBar(
          actionIcon: LucideIcons.download,
          actionLabel: 'backup_now'.tr,
          onPressed: isBusy ? null : _backUp,
        ),
        body: AppBusy(
          isBusy: isBusy,
          child: ListView(
            padding: const EdgeInsets.all(AppSpace.lg),
            children: [
              AppLoading(
                skeleton: const AppCard(
                  padding: EdgeInsets.all(AppSpace.lg),
                  child: SkeletonRow(),
                ),
                // Not "no backup yet" before that is known.
                child: _controller.isLoading.value
                    ? null
                    : _LastBackup(backups.firstOrNull),
              ),
              const SizedBox(height: AppSpace.lg),
              AppLinkGroup(
                title: 'data'.tr,
                links: [
                  AppLink(
                    label: 'restore_backup'.tr,
                    icon: LucideIcons.upload,
                    onTap: _restore,
                  ),
                  AppLink(
                    label: 'reset_all_data'.tr,
                    icon: LucideIcons.trash2,
                    isDestructive: true,
                    onTap: _reset,
                  ),
                ],
              ),
              if (backups.isNotEmpty) ...[
                const SizedBox(height: AppSpace.lg),
                AppLinkGroup(
                  title: 'backups_on_phone'.tr,
                  links: [
                    for (final backup in backups)
                      AppLink(
                        label: formatDateTime('${backup.createdAt}'),
                        detail: backup.name,
                        icon: LucideIcons.database,
                        trailing: const Icon(
                          LucideIcons.share2,
                          size: 18,
                          color: AppColors.muted,
                        ),
                        onTap: () => _share(backup.path),
                      ),
                  ],
                ),
              ],
              if (restores.isNotEmpty) ...[
                const SizedBox(height: AppSpace.lg),
                AppLinkGroup(
                  title: 'restore_history'.tr,
                  links: [
                    for (final restore in restores)
                      AppLink(
                        label: formatDateTime(restore.completedAt),
                        detail: restore.fileName,
                        icon: LucideIcons.history,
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
}

/// Tells how old the newest backup on this phone is.
class _LastBackup extends StatelessWidget {
  const _LastBackup(this.backup);

  final BackupFile? backup;

  @override
  Widget build(BuildContext context) {
    final createdAt = backup?.createdAt;
    final hasBackup = createdAt != null;

    return AppCard(
      padding: const EdgeInsets.all(AppSpace.lg),
      child: Row(
        spacing: AppSpace.md,
        children: [
          Icon(
            hasBackup ? LucideIcons.shieldCheck : LucideIcons.shieldAlert,
            size: 28,
            color: hasBackup ? AppColors.success : AppColors.warning,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text('last_backup'.tr, style: AppText.detail),
                Text(
                  hasBackup ? formatDateTime('$createdAt') : 'no_backup_yet'.tr,
                  style: AppText.title,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
