import 'package:abpos/models/printer_address.dart';
import 'package:get/get.dart';

/// What was typed, or null when nothing was.
String? textOrNull(String value) {
  final text = value.trim();
  return text.isEmpty ? null : text;
}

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

/// Nothing, or a number from 0 to 100, decimals allowed.
String? optionalPercent(String? value) {
  final text = textOrNull(value ?? '');
  if (text == null) return null;
  final number = double.tryParse(text);
  return number != null && number >= 0 && number <= 100
      ? null
      : 'invalid_percent'.tr;
}

/// More than 0, decimals allowed.
String? requiredAmount(String? value) =>
    requiredPrice(value) ??
    (double.parse(value!.trim()) == 0 ? 'invalid_number'.tr : null);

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

String? requiredNetworkAddress(String? value) =>
    requiredText(value) ??
    (NetworkAddress.tryParse(value) == null ? 'invalid_address'.tr : null);

/// How many base units a bigger unit holds: a whole number, 2 or more, because
/// the stock is counted in whole numbers.
String? requiredConversionRate(String? value) {
  final missing = requiredText(value);
  if (missing != null) return missing;
  final number = int.tryParse(value!.trim());
  return number == null || number < 2 ? 'invalid_unit_rate'.tr : null;
}
