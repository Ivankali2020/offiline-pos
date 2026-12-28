import 'dart:io';

/// Where a network printer listens, typed as `192.168.1.50` or
/// `192.168.1.50:9100`.
class PrinterAddress {
  const PrinterAddress(this.host, this.port);

  /// The port of nearly every receipt printer.
  static const defaultPort = 9100;

  static final _format = RegExp(r'^([A-Za-z0-9.-]+)(?::(\d{1,5}))?$');

  final String host;
  final int port;

  /// Null when [text] is not an address.
  static PrinterAddress? tryParse(String? text) {
    final match = _format.firstMatch(text?.trim() ?? '');
    if (match == null) return null;

    final host = match[1]!;
    final port = int.parse(match[2] ?? '$defaultPort');
    if (port < 1 || port > 65535) return null;

    // Without letters it is an IP address, which must be complete.
    final isName = host.contains(RegExp('[A-Za-z]'));
    if (!isName && InternetAddress.tryParse(host) == null) return null;

    return PrinterAddress(host, port);
  }

  @override
  String toString() => port == defaultPort ? host : '$host:$port';
}
