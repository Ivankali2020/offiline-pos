import 'dart:io';

/// How the app reaches a printer. The names are stored in `printers.type`, but
/// old rows can hold any type, so read it from the address instead.
enum PrinterConnection { network, bluetooth }

/// Where to send a receipt.
sealed class PrinterAddress {
  const PrinterAddress();

  PrinterConnection get connection;

  /// Null when [text] is not an address.
  static PrinterAddress? tryParse(String? text) =>
      BluetoothAddress.tryParse(text) ?? NetworkAddress.tryParse(text);
}

/// Typed as `192.168.1.50` or `192.168.1.50:9100`.
class NetworkAddress extends PrinterAddress {
  const NetworkAddress(this.host, this.port);

  /// The port of nearly every receipt printer.
  static const defaultPort = 9100;

  static final _format = RegExp(r'^([A-Za-z0-9.-]+)(?::(\d{1,5}))?$');

  final String host;
  final int port;

  @override
  PrinterConnection get connection => PrinterConnection.network;

  static NetworkAddress? tryParse(String? text) {
    final match = _format.firstMatch(text?.trim() ?? '');
    if (match == null) return null;

    final host = match[1]!;
    final port = int.parse(match[2] ?? '$defaultPort');
    if (port < 1 || port > 65535) return null;

    // Without letters it is an IP address, which must be complete.
    final isName = host.contains(RegExp('[A-Za-z]'));
    if (!isName && InternetAddress.tryParse(host) == null) return null;

    return NetworkAddress(host, port);
  }

  @override
  String toString() => port == defaultPort ? host : '$host:$port';
}

/// The hardware address of a Bluetooth printer, like `DC:0D:30:12:34:56`.
class BluetoothAddress extends PrinterAddress {
  const BluetoothAddress(this.mac);

  static final _format = RegExp(r'^([0-9A-F]{2}:){5}[0-9A-F]{2}$');

  final String mac;

  @override
  PrinterConnection get connection => PrinterConnection.bluetooth;

  static BluetoothAddress? tryParse(String? text) {
    final mac = text?.trim().toUpperCase() ?? '';
    return _format.hasMatch(mac) ? BluetoothAddress(mac) : null;
  }

  @override
  String toString() => mac;
}
