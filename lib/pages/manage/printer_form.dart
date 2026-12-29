import 'package:abpos/controllers/printer_controller.dart';
import 'package:abpos/models/printer.dart';
import 'package:abpos/models/printer_address.dart';
import 'package:abpos/pages/manage/bluetooth_printer_sheet.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/validators.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:abpos/widgets/form/app_choice_cards.dart';
import 'package:abpos/widgets/form/custom_text_field.dart';
import 'package:abpos/widgets/form/form_action_buttons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Sheet to add or edit a receipt printer.
class PrinterForm extends StatefulWidget {
  const PrinterForm({super.key, this.printer});

  final Printer? printer;

  static Future<void> show(BuildContext context, {Printer? printer}) {
    return AppBottomSheet.show<void>(
      context,
      title: printer == null ? 'add_printer'.tr : 'edit_printer'.tr,
      child: PrinterForm(printer: printer),
    );
  }

  @override
  State<PrinterForm> createState() => _PrinterFormState();
}

class _PrinterFormState extends State<PrinterForm> {
  final _controller = Get.find<PrinterController>();
  final _formKey = GlobalKey<FormState>();
  late final _old = widget.printer;
  late final _name = TextEditingController(text: _old?.name);
  final _networkAddress = TextEditingController();
  final _bluetoothAddress = TextEditingController();
  var _connection = PrinterConnection.network;

  /// The first printer is always the default, and it stays the default until
  /// another one takes over.
  late final _canChooseDefault =
      _controller.printers.isNotEmpty && !(_old?.isDefault ?? false);
  late bool _isDefault = !_canChooseDefault;
  bool _isSaving = false;

  TextEditingController get _address => switch (_connection) {
    PrinterConnection.network => _networkAddress,
    PrinterConnection.bluetooth => _bluetoothAddress,
  };

  @override
  void initState() {
    super.initState();
    _connection =
        PrinterAddress.tryParse(_old?.address)?.connection ?? _connection;
    _address.text = _old?.address ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    _networkAddress.dispose();
    _bluetoothAddress.dispose();
    super.dispose();
  }

  Future<void> _chooseBluetoothPrinter() async {
    final device = await BluetoothPrinterSheet.show(context);
    if (device == null || !mounted) return;

    _bluetoothAddress.text = device.address;
    if (_name.text.trim().isEmpty) _name.text = device.displayName;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final now = DateTime.now().toIso8601String();
    final printer = Printer(
      id: _old?.id,
      name: _name.text.trim(),
      type: _connection.name,
      address: _address.text.trim(),
      isDefault: _isDefault,
      createdAt: _old == null ? now : _old.createdAt,
      updatedAt: now,
    );
    try {
      await (_old == null
          ? _controller.addPrinter(printer)
          : _controller.updatePrinter(printer));
      if (mounted) Navigator.pop(context);
    } catch (error, stack) {
      debugPrint('Saving the printer failed: $error\n$stack');
      Get.snackbar('error'.tr, 'save_failed'.tr);
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteractionIfError,
      child: Column(
        spacing: AppSpace.xl,
        children: [
          AppChoiceCards(
            label: 'printer_connection'.tr,
            options: {
              PrinterConnection.network: 'wifi_or_lan'.tr,
              PrinterConnection.bluetooth: 'bluetooth'.tr,
            },
            selected: _connection,
            onSelected: (value) => setState(() => _connection = value),
          ),
          switch (_connection) {
            PrinterConnection.network => CustomTextField(
              key: ValueKey(_connection),
              controller: _networkAddress,
              label: 'printer_address'.tr,
              isRequired: true,
              keyboardType: TextInputType.url,
              validator: requiredNetworkAddress,
            ),
            PrinterConnection.bluetooth => CustomTextField(
              key: ValueKey(_connection),
              controller: _bluetoothAddress,
              label: 'bluetooth_printer'.tr,
              isRequired: true,
              readOnly: true,
              suffixIcon: const Icon(LucideIcons.search, size: 18),
              onTap: _chooseBluetoothPrinter,
              validator: requiredText,
            ),
          },
          CustomTextField(
            controller: _name,
            label: 'name'.tr,
            isRequired: true,
            validator: requiredText,
          ),
          if (_canChooseDefault)
            SwitchListTile(
              value: _isDefault,
              onChanged: (value) => setState(() => _isDefault = value),
              contentPadding: EdgeInsets.zero,
              title: Text('set_as_default'.tr, style: AppText.body),
            ),
          FormActionButtons(onConfirm: _save, isLoading: _isSaving),
        ],
      ),
    );
  }
}
