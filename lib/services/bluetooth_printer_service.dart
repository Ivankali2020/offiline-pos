import 'package:flutter/services.dart';
import 'package:flutter_classic_bluetooth/flutter_classic_bluetooth.dart';
import 'package:get/get.dart';

/// Why Bluetooth can't be used right now.
enum BluetoothProblem implements Exception {
  unsupported('bluetooth_unsupported'),
  off('bluetooth_off'),
  denied('bluetooth_denied'),

  /// Android no longer asks, so only its settings can help.
  blocked('bluetooth_blocked'),
  locationOff('bluetooth_location_off');

  const BluetoothProblem(this._messageKey);

  final String _messageKey;

  String get message => _messageKey.tr;

  bool get isSolvedInSettings => this == blocked || this == locationOff;

  Future<void> openSettings() => this == locationOff
      ? FlutterClassicBluetooth().openLocationSettings()
      : FlutterClassicBluetooth().openAppSettings();
}

/// Finds Bluetooth printers and sends receipts to them. Its methods ask for the
/// permission and turn Bluetooth on, and throw a [BluetoothProblem] when the
/// user refuses. Works on Android only.
abstract final class BluetoothPrinterService {
  static final _bluetooth = FlutterClassicBluetooth();

  /// See `BluetoothPrintChannel.kt`.
  static const _printChannel = MethodChannel('abpos/bluetooth_print');

  static Future<List<BtcDevice>> findPaired() async {
    await _getReady({BtcPermission.connect});
    return _bluetooth.getPairedDevices();
  }

  /// Reports the devices nearby one by one, for about 15 seconds or until
  /// [stopSearch]. The same device can come twice, first without its name.
  static Future<void> search(void Function(BtcDevice device) onFound) async {
    await _getReady({BtcPermission.scan, BtcPermission.connect});
    // Without location, Android 11 and older find nothing and don't say why.
    if (await _bluetooth.isLocationServiceRequired() &&
        !await _bluetooth.isLocationServiceEnabled()) {
      throw BluetoothProblem.locationOff;
    }

    // Starts listening first, so that no device is missed.
    final end = _bluetooth.discoveryState
        .skipWhile((isSearching) => !isSearching)
        .firstWhere((isSearching) => !isSearching);
    final devices = _bluetooth.discoveryResults.listen(onFound);
    try {
      await _bluetooth.startDiscovery();
      await end.timeout(const Duration(seconds: 30), onTimeout: () => false);
    } finally {
      await devices.cancel();
    }
  }

  static Future<void> stopSearch() async {
    if (await _bluetooth.isDiscovering()) await _bluetooth.stopDiscovery();
  }

  /// Lets Android ask for the PIN of [device]. False when they did not pair.
  static Future<bool> pair(BtcDevice device) async {
    if (device.bondState == BtcBondState.bonded) return true;

    await stopSearch();
    if (!await _bluetooth.bondDevice(device.address)) return false;

    final result = await _bluetooth
        .bondState(device.address)
        .skipWhile((state) => state == BtcBondState.none)
        .firstWhere((state) => state != BtcBondState.bonding)
        .timeout(
          const Duration(minutes: 1),
          onTimeout: () => BtcBondState.none,
        );
    return result == BtcBondState.bonded;
  }

  /// Throws a [PlatformException] with the code `offline` when the printer
  /// does not answer.
  static Future<void> send(List<int> payload, String address) async {
    await _getReady({BtcPermission.connect});
    await _printChannel.invokeMethod<void>('print', {
      'address': address,
      'bytes': Uint8List.fromList(payload),
    });
  }

  static Future<void> _getReady(Set<BtcPermission> permissions) async {
    if (!await _bluetooth.isSupported()) throw BluetoothProblem.unsupported;

    switch (await _bluetooth.requestPermissions(permissions: permissions)) {
      case BtcPermissionStatus.denied:
        throw BluetoothProblem.denied;
      case BtcPermissionStatus.permanentlyDenied:
        throw BluetoothProblem.blocked;
      case BtcPermissionStatus.granted || BtcPermissionStatus.notRequired:
        break;
    }

    if (!await _bluetooth.isEnabled() && !await _bluetooth.enableBluetooth()) {
      throw BluetoothProblem.off;
    }
  }
}
