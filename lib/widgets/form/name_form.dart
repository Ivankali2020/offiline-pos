import 'dart:async';

import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/validators.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:abpos/widgets/form/custom_text_field.dart';
import 'package:abpos/widgets/form/form_action_buttons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Sheet for records that only have a name and sometimes a description.
class NameForm extends StatefulWidget {
  const NameForm({
    super.key,
    required this.name,
    required this.description,
    required this.onSave,
    this.hasDescription = true,
    this.nameValidator = requiredText,
  });

  final String name;
  final String description;
  final bool hasDescription;
  final FormFieldValidator<String> nameValidator;
  final FutureOr<void> Function(String name, String description) onSave;

  static Future<void> show(
    BuildContext context, {
    required String title,
    String? name,
    String? description,
    bool hasDescription = true,
    FormFieldValidator<String> nameValidator = requiredText,
    required FutureOr<void> Function(String name, String description) onSave,
  }) {
    return AppBottomSheet.show<void>(
      context,
      title: title,
      child: NameForm(
        name: name ?? '',
        description: description ?? '',
        hasDescription: hasDescription,
        nameValidator: nameValidator,
        onSave: onSave,
      ),
    );
  }

  @override
  State<NameForm> createState() => _NameFormState();
}

class _NameFormState extends State<NameForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.name);
  late final _description = TextEditingController(text: widget.description);
  bool _isSaving = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      await widget.onSave(_name.text.trim(), _description.text.trim());
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        spacing: AppSpace.xl,
        children: [
          CustomTextField(
            controller: _name,
            label: 'name'.tr,
            isRequired: true,
            validator: widget.nameValidator,
          ),
          if (widget.hasDescription)
            CustomTextField(
              controller: _description,
              label: 'description'.tr,
              maxLines: 3,
            ),
          FormActionButtons(onConfirm: _save, isLoading: _isSaving),
        ],
      ),
    );
  }
}
