import 'package:abpos/widgets/form/custom_text_field.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// An optional date, kept in [controller] as `yyyy-MM-dd`.
class CustomDateField extends StatelessWidget {
  const CustomDateField({
    super.key,
    required this.controller,
    required this.label,
  });

  final TextEditingController controller;
  final String label;

  Future<void> _pick(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(controller.text.trim()) ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      controller.text = DateFormat('yyyy-MM-dd').format(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, value, _) => CustomTextField(
        controller: controller,
        label: label,
        readOnly: true,
        onTap: () => _pick(context),
        suffixIcon: value.text.isEmpty
            ? const Icon(LucideIcons.calendar, size: 18)
            : IconButton(
                icon: const Icon(LucideIcons.x, size: 18),
                onPressed: controller.clear,
              ),
      ),
    );
  }
}
