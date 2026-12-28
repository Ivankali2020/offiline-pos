import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/form/custom_text_field.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// A date, kept in [controller] as `yyyy-MM-dd`. It can be removed again unless
/// [isRequired].
class CustomDateField extends StatelessWidget {
  const CustomDateField({
    super.key,
    required this.controller,
    required this.label,
    this.isRequired = false,
  });

  final TextEditingController controller;
  final String label;
  final bool isRequired;

  Future<void> _pick(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(controller.text.trim()) ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      controller.text = formatDateInput(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, value, _) => CustomTextField(
        controller: controller,
        label: label,
        isRequired: isRequired,
        readOnly: true,
        onTap: () => _pick(context),
        suffixIcon: isRequired || value.text.isEmpty
            ? const Icon(LucideIcons.calendar, size: 18)
            : IconButton(
                icon: const Icon(LucideIcons.x, size: 18),
                onPressed: controller.clear,
              ),
      ),
    );
  }
}
