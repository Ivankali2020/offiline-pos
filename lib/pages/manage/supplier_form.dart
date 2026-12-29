import 'package:abpos/controllers/supplier_controller.dart';
import 'package:abpos/models/supplier.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/validators.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:abpos/widgets/form/custom_text_field.dart';
import 'package:abpos/widgets/form/form_action_buttons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The sheet that adds a supplier, or edits [supplier].
class SupplierForm extends StatefulWidget {
  const SupplierForm({super.key, this.supplier});

  final Supplier? supplier;

  static Future<void> show(BuildContext context, [Supplier? supplier]) {
    return AppBottomSheet.show<void>(
      context,
      title: supplier == null ? 'add_supplier'.tr : 'edit_supplier'.tr,
      child: SupplierForm(supplier: supplier),
    );
  }

  @override
  State<SupplierForm> createState() => _SupplierFormState();
}

class _SupplierFormState extends State<SupplierForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.supplier?.name);
  late final _phone = TextEditingController(text: widget.supplier?.phone);
  late final _email = TextEditingController(text: widget.supplier?.email);
  late final _address = TextEditingController(text: widget.supplier?.address);
  bool _isSaving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final controller = Get.find<SupplierController>();
    final now = DateTime.now().toIso8601String();
    final supplier = Supplier(
      id: widget.supplier?.id,
      name: _name.text.trim(),
      phone: textOrNull(_phone.text),
      email: textOrNull(_email.text),
      address: textOrNull(_address.text),
      createdAt: widget.supplier?.createdAt ?? now,
      updatedAt: now,
    );
    try {
      await (widget.supplier == null
          ? controller.addSupplier(supplier)
          : controller.updateSupplier(supplier));
      if (mounted) Navigator.pop(context);
    } catch (error, stack) {
      debugPrint('Saving the supplier failed: $error\n$stack');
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
          CustomTextField(
            controller: _name,
            label: 'name'.tr,
            isRequired: true,
            validator: requiredText,
          ),
          CustomTextField(
            controller: _phone,
            label: 'phone'.tr,
            keyboardType: TextInputType.phone,
          ),
          CustomTextField(
            controller: _email,
            label: 'email'.tr,
            keyboardType: TextInputType.emailAddress,
          ),
          CustomTextField(
            controller: _address,
            label: 'address_about'.tr,
            maxLines: 2,
          ),
          FormActionButtons(onConfirm: _save, isLoading: _isSaving),
        ],
      ),
    );
  }
}
