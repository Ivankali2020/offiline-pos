import 'dart:async';
import 'dart:io';

import 'package:abpos/controllers/printer_controller.dart';
import 'package:abpos/models/printer.dart';
import 'package:abpos/models/printer_address.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/services/bluetooth_printer_service.dart';
import 'package:abpos/services/receipt_printer_utils.dart';
import 'package:abpos/widgets/thermal_receipt_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:screenshot/screenshot.dart';

/// Prints [receipt] on [printer], or on the default printer of the Printers
/// page, and tells the user how it went.
Future<void> printReceipt(
  ThermalReceiptWidget receipt, {
  Printer? printer,
}) async {
  final target = printer ?? Get.find<PrinterController>().defaultPrinter;
  if (target == null) {
    _showProblem('no_printers_yet'.tr, 'add_printer_first'.tr);
    return;
  }

  final address = PrinterAddress.tryParse(target.address);
  if (address == null) {
    _showProblem(
      'print_failed'.tr,
      'printer_address_wrong'.trParams({'name': target.name}),
    );
    return;
  }

  try {
    final payload = await _compile(receipt);
    await switch (address) {
      NetworkAddress() => _sendOverNetwork(payload, address),
      BluetoothAddress(:final mac) => BluetoothPrinterService.send(
        payload,
        mac,
      ),
    };
    Get.snackbar('success'.tr, 'print_success'.tr);
  } on BluetoothProblem catch (problem) {
    _showProblem('print_failed'.tr, problem.message);
  } catch (error, stack) {
    debugPrint('Printing on $address failed: $error\n$stack');
    _showProblem(
      'print_failed'.tr,
      _isOffline(error)
          ? _offlineMessage(target, address)
          : 'please_try_again'.tr,
    );
  }
}

bool _isOffline(Object error) =>
    error is SocketException ||
    error is TimeoutException ||
    error is PlatformException && error.code == 'offline';

String _offlineMessage(Printer printer, PrinterAddress address) {
  return switch (address) {
    NetworkAddress() => 'printer_offline'.trParams({
      'name': printer.name,
      'address': '$address',
    }),
    BluetoothAddress() => 'bluetooth_printer_offline'.trParams({
      'name': printer.name,
    }),
  };
}

/// The receipt as an image in the language of the printer.
Future<List<int>> _compile(ThermalReceiptWidget receipt) async {
  final image = await ScreenshotController().captureFromLongWidget(
    receipt,
    pixelRatio: 1.0,
    delay: const Duration(milliseconds: 100),
  );
  if (image.isEmpty) throw StateError('The image of the receipt is empty');
  return compileReceiptPayload(image);
}

Future<void> _sendOverNetwork(List<int> payload, NetworkAddress address) async {
  final socket = await Socket.connect(
    address.host,
    address.port,
    timeout: const Duration(seconds: 5),
  );
  try {
    socket.add(payload);
    // A printer without paper accepts the connection but reads nothing.
    await socket.flush().timeout(const Duration(seconds: 30));
    await socket.close();
  } catch (_) {
    socket.destroy();
    rethrow;
  }
}

/// Says what went wrong, with a button to the Printers page.
void _showProblem(String title, String message) {
  Get.snackbar(
    title,
    message,
    duration: const Duration(seconds: 5),
    mainButton: Get.currentRoute == AppRoutes.printers
        ? null
        : TextButton(
            onPressed: () {
              Get.closeCurrentSnackbar();
              Get.toNamed(AppRoutes.printers);
            },
            child: Text('printers'.tr),
          ),
  );
}
