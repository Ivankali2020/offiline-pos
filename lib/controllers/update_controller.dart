import 'package:abpos/services/update_service.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

enum UpdateStatus {
  /// Not checked since the app was started.
  unknown,
  checking,
  upToDate,
  available,
  downloading,

  /// Downloaded, and waiting to be installed.
  ready,
  failed,
}

/// Finds, downloads and installs new versions of the app.
class UpdateController extends GetxController {
  final status = UpdateStatus.unknown.obs;

  /// The part of the update that is downloaded, 0 to 1.
  final progress = 0.0.obs;
  final currentVersion = ''.obs;

  /// The newest release, if it is newer than this app.
  final release = Rxn<ReleaseInfo>();

  /// Why the status is [UpdateStatus.failed], as a key of the translations.
  String problem = '';

  String? _apkPath;
  String? _apkVersion;

  bool get hasUpdate => release.value != null;

  @override
  void onInit() {
    super.onInit();
    _loadCurrentVersion();
  }

  Future<void> _loadCurrentVersion() async {
    currentVersion.value = await UpdateService.getCurrentVersion();
  }

  Future<void> check() async {
    status.value = UpdateStatus.checking;
    final reason = StringBuffer();
    final latest = await UpdateService.fetchLatestRelease(error: reason);

    if (latest == null) {
      debugPrint('Checking for updates failed: $reason');
      return _fail(switch ('$reason') {
        'no_apk_asset' => 'no_apk_in_release',
        'no_releases' => 'no_releases_found',
        _ => 'update_check_failed',
      });
    }

    if (!UpdateService.isNewer(latest.version, currentVersion.value)) {
      release.value = null;
      status.value = UpdateStatus.upToDate;
      return;
    }
    release.value = latest;
    status.value = _apkVersion == latest.version
        ? UpdateStatus.ready
        : UpdateStatus.available;
  }

  Future<void> download() async {
    final release = this.release.value;
    if (release == null) return;

    progress.value = 0;
    status.value = UpdateStatus.downloading;
    final path = await UpdateService.downloadApk(
      release.apkDownloadUrl,
      onProgress: (value) => progress.value = value,
    );
    if (path == null) return _fail('download_failed');

    _apkPath = path;
    _apkVersion = release.version;
    status.value = UpdateStatus.ready;
    // Lets the app offer it again after a restart.
    await UpdateService.savePendingUpdate(release.version, path);
  }

  /// Opens the installer of the phone.
  Future<void> install() async {
    final path = _apkPath;
    if (path == null) return;

    if (await UpdateService.installApk(path)) {
      await UpdateService.clearPendingUpdate();
    } else {
      _fail('install_failed');
    }
  }

  /// Does again what failed.
  Future<void> retry() => switch (problem) {
    'install_failed' => install(),
    'download_failed' => download(),
    _ => check(),
  };

  /// Finds an update that was downloaded before the app was closed. Returns
  /// true when the user should be asked to install it.
  Future<bool> loadPendingUpdate() async {
    final (version, path) = await UpdateService.getPendingUpdate();
    if (version == null || path == null) return false;

    await _loadCurrentVersion();
    if (!UpdateService.isNewer(version, currentVersion.value)) {
      await UpdateService.clearPendingUpdate();
      return false;
    }

    _apkPath = path;
    _apkVersion = version;
    release.value = ReleaseInfo(
      tagName: 'v$version',
      version: version,
      name: 'Release v$version',
      body: '',
      apkDownloadUrl: '',
      htmlUrl: '',
    );
    status.value = UpdateStatus.ready;
    return await UpdateService.getDismissedVersion() != version;
  }

  /// The user does not want to be asked about this version again.
  Future<void> dismiss() async {
    final version = release.value?.version;
    if (version != null) await UpdateService.setDismissedVersion(version);
  }

  void _fail(String problem) {
    this.problem = problem;
    status.value = UpdateStatus.failed;
  }
}
