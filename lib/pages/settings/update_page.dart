import 'package:abpos/controllers/update_controller.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/app_bottom_action_bar.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_details.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/confirm_action.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Asks to install an update that was downloaded before the last restart.
Future<void> offerPendingUpdate(BuildContext context) async {
  final updates = Get.find<UpdateController>();
  if (!await updates.loadPendingUpdate() || !context.mounted) return;

  final wantsInstall = await confirmAction(
    context,
    title: '${'update_ready'.tr} · v${updates.release.value!.version}',
    message: 'install_update_prompt'.tr,
    cancelLabel: 'later'.tr,
    confirmLabel: 'install_now'.tr,
  );
  if (wantsInstall == true) await updates.install();
  if (wantsInstall == false) await updates.dismiss();
}

/// Looks for a new version of the app, downloads and installs it.
class UpdatePage extends StatefulWidget {
  const UpdatePage({super.key});

  @override
  State<UpdatePage> createState() => _UpdatePageState();
}

class _UpdatePageState extends State<UpdatePage> {
  final _updates = Get.find<UpdateController>();

  @override
  void initState() {
    super.initState();
    // A found or running update stays as it is.
    if (!_updates.hasUpdate && _updates.status.value != UpdateStatus.checking) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _updates.check());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final release = _updates.release.value;
      final notes = release?.body.trim() ?? '';

      return AppPage(
        title: 'check_for_update'.tr,
        bottomBar: _buildMainButton(),
        body: ListView(
          padding: const EdgeInsets.all(AppSpace.lg),
          children: [
            AppCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.lg,
                vertical: AppSpace.xl,
              ),
              child: Column(
                spacing: AppSpace.lg,
                children: [
                  _buildStatus(),
                  const Divider(),
                  AppDetails({
                    'current_version'.tr: 'v${_updates.currentVersion.value}',
                    if (release != null)
                      'new_version_available'.tr: 'v${release.version}',
                  }),
                ],
              ),
            ),
            if (notes.isNotEmpty) ...[
              const SizedBox(height: AppSpace.lg),
              AppSection(
                title: 'whats_new'.tr,
                child: Text(notes, style: AppText.body),
              ),
            ],
          ],
        ),
      );
    });
  }

  Widget _buildStatus() {
    final (icon, color, text) = switch (_updates.status.value) {
      UpdateStatus.unknown || UpdateStatus.checking => (
        null,
        AppColors.primary,
        'checking_for_updates'.tr,
      ),
      UpdateStatus.upToDate => (
        LucideIcons.circleCheck,
        AppColors.success,
        'already_latest_version'.tr,
      ),
      UpdateStatus.available => (
        LucideIcons.download,
        AppColors.primary,
        'update_available'.tr,
      ),
      UpdateStatus.downloading => (
        LucideIcons.download,
        AppColors.primary,
        '${'downloading_update'.tr} ${(_updates.progress.value * 100).toInt()}%',
      ),
      UpdateStatus.ready => (
        LucideIcons.circleCheck,
        AppColors.success,
        'update_ready'.tr,
      ),
      UpdateStatus.failed => (
        LucideIcons.circleAlert,
        AppColors.danger,
        _updates.problem.tr,
      ),
    };

    return Column(
      spacing: AppSpace.lg,
      children: [
        SizedBox.square(
          dimension: 40,
          child: icon == null
              ? const CircularProgressIndicator()
              : Icon(icon, size: 40, color: color),
        ),
        Text(text, textAlign: TextAlign.center, style: AppText.strong),
        if (_updates.status.value == UpdateStatus.downloading)
          LinearProgressIndicator(
            value: _updates.progress.value,
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
          ),
      ],
    );
  }

  Widget _buildMainButton() {
    final (icon, label, action) = switch (_updates.status.value) {
      UpdateStatus.available => (
        LucideIcons.download,
        'download_update',
        _updates.download,
      ),
      UpdateStatus.ready => (
        LucideIcons.packageCheck,
        'install_now',
        _updates.install,
      ),
      UpdateStatus.failed => (LucideIcons.rotateCw, 'retry', _updates.retry),
      UpdateStatus.upToDate => (
        LucideIcons.rotateCw,
        'check_again',
        _updates.check,
      ),
      UpdateStatus.unknown ||
      UpdateStatus.checking => (LucideIcons.rotateCw, 'check_again', null),
      UpdateStatus.downloading => (
        LucideIcons.download,
        'download_update',
        null,
      ),
    };

    return AppBottomActionBar(
      actionIcon: icon,
      actionLabel: label.tr,
      onPressed: action,
    );
  }
}
