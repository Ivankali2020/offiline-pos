import 'package:abpos/controllers/settings_controller.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

final _number = NumberFormat('#,##0', 'en_US');

String formatNumber(num value) => _number.format(value);

String currencySymbol() {
  if (!Get.isRegistered<SettingsController>()) return 'Ks';
  final symbol = Get.find<SettingsController>().settings.value?.currencySymbol
      .trim();
  return symbol == null || symbol.isEmpty ? 'Ks' : symbol;
}

/// `12,000 Ks`. Printed receipts format their own amounts.
String formatMoney(num value) => '${formatNumber(value)} ${currencySymbol()}';

String formatDate(DateTime value) => DateFormat('dd MMM yyyy').format(value);

/// Formats a `created_at` text from the database.
String formatDateTime(String? raw) {
  if (raw == null || raw.trim().isEmpty) return 'unknown_date'.tr;
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return raw;
  return DateFormat('dd MMM yyyy, hh:mm a').format(parsed);
}
