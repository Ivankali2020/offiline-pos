import 'package:abpos/services/bluetooth_printer_service.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:flutter/material.dart';
import 'package:flutter_classic_bluetooth/flutter_classic_bluetooth.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Searches for Bluetooth printers and pairs with the chosen one.
class BluetoothPrinterSheet extends StatefulWidget {
  const BluetoothPrinterSheet({super.key});

  static Future<BtcDevice?> show(BuildContext context) {
    return AppBottomSheet.show<BtcDevice>(
      context,
      title: 'bluetooth_printer'.tr,
      child: const BluetoothPrinterSheet(),
    );
  }

  @override
  State<BluetoothPrinterSheet> createState() => _BluetoothPrinterSheetState();
}

class _BluetoothPrinterSheetState extends State<BluetoothPrinterSheet> {
  /// By address, the paired ones first.
  final _devices = <String, BtcDevice>{};
  bool _isSearching = false;
  BluetoothProblem? _problem;

  /// The address of the device that is being paired.
  String? _pairing;

  @override
  void initState() {
    super.initState();
    _search();
  }

  @override
  void dispose() {
    BluetoothPrinterService.stopSearch().ignore();
    super.dispose();
  }

  void _add(BtcDevice device) {
    if (!mounted) return;
    setState(
      () => _devices.update(
        device.address,
        (known) => known.mergedWith(device),
        ifAbsent: () => device,
      ),
    );
  }

  Future<void> _search() async {
    setState(() {
      _isSearching = true;
      _problem = null;
    });
    try {
      (await BluetoothPrinterService.findPaired()).forEach(_add);
      if (mounted) await BluetoothPrinterService.search(_add);
    } on BluetoothProblem catch (problem) {
      _problem = problem;
    } catch (error, stack) {
      debugPrint('Searching for printers failed: $error\n$stack');
      Get.snackbar('error'.tr, 'please_try_again'.tr);
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  Future<void> _choose(BtcDevice device) async {
    setState(() => _pairing = device.address);
    var isPaired = false;
    try {
      isPaired = await BluetoothPrinterService.pair(device);
    } catch (error, stack) {
      debugPrint('Pairing with ${device.address} failed: $error\n$stack');
    }
    if (!mounted) return;

    if (isPaired) {
      Navigator.pop(context, device);
    } else {
      setState(() => _pairing = null);
      Get.snackbar('error'.tr, 'bluetooth_pair_failed'.tr);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.md,
      children: [
        for (final device in _devices.values) _buildDevice(device),
        if (_isSearching)
          _buildSearching()
        else ...[
          if (_problem case final problem?)
            AppEmptyState(
              icon: LucideIcons.bluetoothOff,
              message: problem.message,
              actionLabel: problem.isSolvedInSettings
                  ? 'open_settings'.tr
                  : null,
              onAction: problem.openSettings,
            )
          else if (_devices.isEmpty)
            AppEmptyState(
              icon: LucideIcons.bluetooth,
              message: 'no_bluetooth_printers'.tr,
            ),
          OutlinedButton(
            onPressed: _pairing == null ? _search : null,
            child: Text('search_again'.tr),
          ),
        ],
      ],
    );
  }

  Widget _buildDevice(BtcDevice device) {
    final hasName = device.displayName != device.address;

    return AppListTile(
      title: device.displayName,
      detail: hasName ? device.address : null,
      icon: LucideIcons.bluetooth,
      badge: _pairing == device.address
          ? AppBadge('pairing'.tr, color: AppColors.warning)
          : device.bondState == BtcBondState.bonded
          ? AppBadge('paired'.tr, color: AppColors.success)
          : null,
      onTap: _pairing == null ? () => _choose(device) : null,
    );
  }

  Widget _buildSearching() {
    return Padding(
      padding: const EdgeInsets.all(AppSpace.md),
      child: Row(
        spacing: AppSpace.md,
        children: [
          const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          Expanded(
            child: Text('searching_bluetooth'.tr, style: AppText.detail),
          ),
        ],
      ),
    );
  }
}
