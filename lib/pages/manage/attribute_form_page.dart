import 'package:abpos/controllers/attribute_controller.dart';
import 'package:abpos/models/attribute.dart';
import 'package:abpos/models/attribute_value.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/color_code.dart';
import 'package:abpos/utils/validators.dart';
import 'package:abpos/widgets/app_bottom_action_bar.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/color_dot.dart';
import 'package:abpos/widgets/color_picker_sheet.dart';
import 'package:abpos/widgets/confirm_delete.dart';
import 'package:abpos/widgets/form/add_button.dart';
import 'package:abpos/widgets/form/custom_dropdown_field.dart';
import 'package:abpos/widgets/form/custom_text_field.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Adds an attribute, or edits the one passed as the route argument.
class AttributeFormPage extends StatefulWidget {
  const AttributeFormPage({super.key});

  @override
  State<AttributeFormPage> createState() => _AttributeFormPageState();
}

class _AttributeFormPageState extends State<AttributeFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _controller = Get.find<AttributeController>();
  final _old = Get.arguments as Attribute?;
  late final _name = TextEditingController(text: _old?.name.trim());
  late String _type = _old?.isColor ?? false
      ? Attribute.colorType
      : Attribute.textType;
  late final List<_ValueDraft> _values;
  final _removedIds = <int>[];
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final old = _old;
    _values = [
      if (old != null)
        for (final value in _controller.valuesOf(old)) _ValueDraft(value),
    ];
    if (_values.isEmpty) _values.add(_ValueDraft());
  }

  @override
  void dispose() {
    _name.dispose();
    for (final value in _values) {
      value.text.dispose();
    }
    super.dispose();
  }

  Future<void> _removeValue(_ValueDraft value) async {
    final id = value.old?.id;
    if (id != null) {
      if (await _controller.isValueUsed(id)) {
        showInUseError(value.old!.value.trim());
        return;
      }
      if (!mounted) return;
      _removedIds.add(id);
    }
    setState(() => _values.remove(value));
    // Its field is still on the screen until the next frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => value.text.dispose());
  }

  Future<void> _pickColor(_ValueDraft value) async {
    final color = await ColorPickerSheet.show(
      context,
      title: 'color'.tr,
      selected: value.color,
    );
    if (color != null && mounted) setState(() => value.color = color);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final now = DateTime.now().toIso8601String();
    final isColor = _type == Attribute.colorType;
    try {
      await _controller.saveAttribute(
        Attribute(
          id: _old?.id,
          sellerId: _old?.sellerId ?? 1,
          name: _name.text.trim(),
          type: _type,
          createdAt: _old == null ? now : _old.createdAt,
          updatedAt: now,
        ),
        values: [
          for (final _ValueDraft(:old, :text, :color) in _values)
            // A new row that was left empty is not a value.
            if (text.text.trim().isNotEmpty)
              AttributeValue(
                id: old?.id,
                attributeId: _old?.id ?? 0,
                value: text.text.trim(),
                colorCode: isColor && color != null
                    ? formatColorCode(color)
                    : null,
                createdAt: old == null ? now : old.createdAt,
                updatedAt: now,
              ),
        ],
        removedValueIds: _removedIds,
      );
      if (mounted) Navigator.pop(context);
    } catch (error, stack) {
      debugPrint('Saving the attribute failed: $error\n$stack');
      Get.snackbar('error'.tr, 'save_failed'.tr);
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: _old == null ? 'new_attribute'.tr : 'edit_attribute'.tr,
      bottomBar: AppBottomActionBar(
        actionLabel: 'save'.tr,
        onPressed: _isSaving ? null : _save,
      ),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteractionIfError,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpace.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.md,
            children: [
              AppSection(
                title: 'attribute_details'.tr,
                child: Column(
                  spacing: AppSpace.xl,
                  children: [
                    CustomTextField(
                      controller: _name,
                      label: 'name'.tr,
                      isRequired: true,
                      validator: requiredText,
                    ),
                    CustomDropdownField<String>(
                      label: 'attribute_type'.tr,
                      value: _type,
                      items: [
                        for (final type in Attribute.types)
                          DropdownMenuItem(value: type, child: Text(type.tr)),
                      ],
                      onChanged: (type) =>
                          setState(() => _type = type ?? _type),
                    ),
                  ],
                ),
              ),
              AppSection(title: 'attribute_values'.tr, child: _buildValues()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildValues() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final value in _values)
          Padding(
            key: ObjectKey(value),
            padding: const EdgeInsets.only(bottom: AppSpace.lg),
            child: _buildValue(value),
          ),
        AddButton(
          label: 'add_value'.tr,
          onPressed: () => setState(() => _values.add(_ValueDraft())),
        ),
      ],
    );
  }

  Widget _buildValue(_ValueDraft value) {
    return Row(
      children: [
        if (_type == Attribute.colorType)
          Padding(
            padding: const EdgeInsets.only(right: AppSpace.md),
            child: Tooltip(
              message: 'color'.tr,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => _pickColor(value),
                child: ColorDot(
                  value.color,
                  size: 44,
                  child: value.color == null
                      ? const Icon(
                          LucideIcons.palette,
                          size: 18,
                          color: AppColors.muted,
                        )
                      : null,
                ),
              ),
            ),
          ),
        Expanded(
          child: CustomTextField(
            controller: value.text,
            label: 'attribute_value'.tr,
            // Products may use a stored value, so it is removed, not emptied.
            validator: value.old == null ? null : requiredText,
          ),
        ),
        IconButton(
          tooltip: 'remove'.tr,
          icon: const Icon(LucideIcons.x, size: 18),
          onPressed: () => _removeValue(value),
        ),
      ],
    );
  }
}

/// One row of the values.
class _ValueDraft {
  _ValueDraft([this.old])
    : text = TextEditingController(text: old?.value.trim()),
      color = parseColorCode(old?.colorCode);

  final AttributeValue? old;
  final TextEditingController text;
  Color? color;
}
