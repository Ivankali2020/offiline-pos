import 'package:abpos/theme/app_theme.dart';
import 'package:flutter/material.dart';

class CustomDropdownField<T> extends StatelessWidget {
  final T? value;
  final String label;
  final bool isRequired;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final String? Function(T?)? validator;
  final bool isDense;
  final Widget? hint;

  const CustomDropdownField({
    super.key,
    this.value,
    required this.label,
    required this.items,
    this.onChanged,
    this.isRequired = false,
    this.validator,
    this.isDense = true,
    this.hint,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      initialValue: value,
      items: items,
      onChanged: onChanged,
      validator: validator,
      isDense: isDense,
      // Cuts long names instead of overflowing.
      isExpanded: true,
      hint: hint,
      style: AppText.body.withAppFont(context),
      decoration: InputDecoration(
        labelText: isRequired ? '$label *' : label,
        floatingLabelBehavior: FloatingLabelBehavior.always,
      ),
    );
  }
}
