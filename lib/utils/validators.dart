import 'package:get/get.dart';

String? requiredText(String? value) =>
    value == null || value.trim().isEmpty ? 'required_field'.tr : null;

/// 0 or more, decimals allowed.
String? requiredPrice(String? value) {
  final missing = requiredText(value);
  if (missing != null) return missing;
  final number = double.tryParse(value!.trim());
  return number == null || !number.isFinite || number < 0
      ? 'invalid_number'.tr
      : null;
}

/// A whole number, 1 or more.
String? requiredQuantity(String? value) =>
    requiredCount(value) ??
    (int.parse(value!.trim()) == 0 ? 'invalid_number'.tr : null);

/// A whole number, 0 or more.
String? requiredCount(String? value) {
  final missing = requiredText(value);
  if (missing != null) return missing;
  final number = int.tryParse(value!.trim());
  return number == null || number < 0 ? 'invalid_number'.tr : null;
}
