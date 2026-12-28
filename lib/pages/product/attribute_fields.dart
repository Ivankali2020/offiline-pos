import 'dart:convert';

import 'package:abpos/controllers/attribute_controller.dart';
import 'package:abpos/models/attribute.dart';
import 'package:abpos/models/attribute_value.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/form/custom_dropdown_field.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// One attribute being chosen, for example Color and then Red.
class AttributeDraft {
  AttributeDraft({this.attribute, this.value, this.values = const []});

  Attribute? attribute;
  AttributeValue? value;

  /// What can be chosen for [attribute].
  List<AttributeValue> values;

  bool get isComplete => attribute?.id != null && value?.id != null;

  /// Loads the drafts for stored pairs of ids. Deleted attributes are skipped.
  static Future<List<AttributeDraft>> load(
    Iterable<({int attributeId, int valueId})> pairs,
  ) async {
    final controller = Get.find<AttributeController>();
    if (controller.attributes.isEmpty) await controller.loadAttributes();

    final drafts = <AttributeDraft>[];
    for (final (:attributeId, :valueId) in pairs) {
      final attribute = controller.attributes.firstWhereOrNull(
        (attribute) => attribute.id == attributeId,
      );
      if (attribute == null) continue;
      final values = await controller.loadValuesForAttribute(attributeId);
      drafts.add(
        AttributeDraft(
          attribute: attribute,
          value: values.firstWhereOrNull((value) => value.id == valueId),
          values: values,
        ),
      );
    }
    return drafts;
  }
}

/// The `attributes` text of a variant: a JSON list.
abstract final class VariantAttributes {
  static List<Map<String, Object?>> _decode(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final items = jsonDecode(raw);
      return items is List
          ? items.whereType<Map<String, Object?>>().toList()
          : const [];
    } on FormatException {
      return const [];
    }
  }

  static Future<List<AttributeDraft>> load(String? raw) {
    return AttributeDraft.load([
      for (final item in _decode(raw))
        if ((item['attribute_id'], item['value_id']) case (
          final int attributeId,
          final int valueId,
        ))
          (attributeId: attributeId, valueId: valueId),
    ]);
  }

  static String? encode(List<AttributeDraft> drafts) {
    final items = [
      for (final AttributeDraft(:attribute, :value, :isComplete) in drafts)
        if (isComplete)
          {
            'attribute_id': attribute?.id,
            'attribute_name': attribute?.name,
            'attribute_type': attribute?.type,
            'value_id': value?.id,
            'value': value?.value,
            'color_code': value?.colorCode,
          },
    ];
    return items.isEmpty ? null : jsonEncode(items);
  }

  /// `Color: Red, Size: M`
  static String describe(String? raw) => [
    for (final {'attribute_name': name, 'value': value} in _decode(
      raw,
    ).where((item) => item['attribute_name'] != null && item['value'] != null))
      '$name: $value',
  ].join(', ');
}

/// Rows to choose attributes. Changes [drafts] in place.
class AttributeFields extends StatefulWidget {
  const AttributeFields({super.key, required this.drafts});

  final List<AttributeDraft> drafts;

  @override
  State<AttributeFields> createState() => _AttributeFieldsState();
}

class _AttributeFieldsState extends State<AttributeFields> {
  final _controller = Get.find<AttributeController>();

  Future<void> _selectAttribute(AttributeDraft draft, int? id) async {
    final attribute = _controller.attributes.firstWhereOrNull(
      (attribute) => attribute.id == id,
    );
    if (id == null || attribute == null) return;

    final values = await _controller.loadValuesForAttribute(id);
    if (!mounted) return;
    setState(() {
      draft
        ..attribute = attribute
        ..value = null
        ..values = values;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final draft in widget.drafts)
          Padding(
            key: ObjectKey(draft),
            padding: const EdgeInsets.only(bottom: AppSpace.lg),
            child: _buildRow(draft),
          ),
        AddButton(
          label: 'add_attribute'.tr,
          onPressed: () => setState(() => widget.drafts.add(AttributeDraft())),
        ),
      ],
    );
  }

  Widget _buildRow(AttributeDraft draft) {
    final hasNoValues = draft.attribute != null && draft.values.isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: CustomDropdownField<int>(
                label: 'attribute_singular'.tr,
                value: draft.attribute?.id,
                items: [
                  for (final attribute in _controller.attributes)
                    DropdownMenuItem(
                      value: attribute.id,
                      child: Text(attribute.name),
                    ),
                ],
                onChanged: (id) => _selectAttribute(draft, id),
              ),
            ),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: CustomDropdownField<int>(
                // Another attribute starts with an empty value.
                key: ValueKey(draft.attribute?.id),
                label: 'attribute_value'.tr,
                value: draft.value?.id,
                items: [
                  for (final value in draft.values)
                    DropdownMenuItem(
                      value: value.id,
                      child: _buildValue(value),
                    ),
                ],
                onChanged: draft.values.isEmpty
                    ? null
                    : (id) => draft.value = draft.values.firstWhereOrNull(
                        (value) => value.id == id,
                      ),
              ),
            ),
            IconButton(
              tooltip: 'remove'.tr,
              icon: const Icon(LucideIcons.x, size: 18),
              onPressed: () => setState(() => widget.drafts.remove(draft)),
            ),
          ],
        ),
        if (hasNoValues)
          Text(
            'no_values_for_attribute'.tr,
            style: AppText.detail.copyWith(color: AppColors.danger),
          ),
      ],
    );
  }

  Widget _buildValue(AttributeValue value) {
    final color = _parseColor(value.colorCode);
    return Row(
      children: [
        if (color != null)
          Container(
            width: 14,
            height: 14,
            margin: const EdgeInsets.only(right: AppSpace.sm),
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
            ),
          ),
        Expanded(
          child: Text(
            value.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  static Color? _parseColor(String? code) {
    final hex = code?.trim().replaceFirst('#', '') ?? '';
    final value = hex.length == 6 ? int.tryParse('FF$hex', radix: 16) : null;
    return value == null ? null : Color(value);
  }
}

/// Adds a line to the list above it.
class AddButton extends StatelessWidget {
  const AddButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      style: TextButton.styleFrom(padding: EdgeInsets.zero),
      icon: const Icon(LucideIcons.plus, size: 18),
      label: Text(label),
    );
  }
}
