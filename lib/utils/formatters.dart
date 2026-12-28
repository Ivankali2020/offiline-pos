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

/// A price for a text field: no separators, and decimals only when it has some.
String formatForInput(double? value) {
  if (value == null) return '0';
  return value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toString();
}

/// [text], or [fallback] when there is none.
String textOr(String? text, String fallback) {
  final value = text?.trim() ?? '';
  return value.isEmpty ? fallback : value;
}

/// Text without HTML. Imported product descriptions look like `<p>Text</p>`.
String plainText(String? value) => (value ?? '')
    .replaceAll(RegExp(r'<br\s*/?>|</p>', caseSensitive: false), '\n')
    .replaceAll(RegExp('</?[a-zA-Z][^>]*>'), '')
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&amp;', '&')
    .trim();

/// `1 order` or `24 orders`. [noun] needs the keys `one_<noun>` and
/// `n_<noun>` in the translations.
String formatCount(String noun, int count) => count == 1
    ? 'one_$noun'.tr
    : 'n_$noun'.trParams({'n': formatNumber(count)});

String formatDate(DateTime value) => DateFormat('dd MMM yyyy').format(value);

/// `March 2026`
String formatMonth(DateTime value) => DateFormat('MMMM yyyy').format(value);

String formatTime(DateTime value) => DateFormat('hh:mm a').format(value);

/// `Today`, `Yesterday` or the date.
String formatDay(DateTime value) {
  final now = DateTime.now();
  final day = DateTime(value.year, value.month, value.day);
  if (day == DateTime(now.year, now.month, now.day)) return 'today'.tr;
  if (day == DateTime(now.year, now.month, now.day - 1)) return 'yesterday'.tr;
  return formatDate(value);
}

/// `2026-03-06`, the text of a `CustomDateField`.
String formatDateInput(DateTime value) =>
    DateFormat('yyyy-MM-dd').format(value);

/// The day in [input], a [formatDateInput] text, at the time of day of [time].
DateTime atTimeOf(String input, DateTime time) {
  final day = DateTime.parse(input.trim());
  return DateTime(
    day.year,
    day.month,
    day.day,
    time.hour,
    time.minute,
    time.second,
  );
}

/// Formats a `created_at` text from the database.
String formatDateTime(String? raw) {
  if (raw == null || raw.trim().isEmpty) return 'unknown_date'.tr;
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return raw;
  return DateFormat('dd MMM yyyy, hh:mm a').format(parsed);
}

/// The date line of a receipt, `28 Dec 2026 • 02:45 PM`.
String formatReceiptDate(String? raw) {
  if (raw == null || raw.trim().isEmpty) return '-';
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return raw;
  return DateFormat('dd MMM yyyy • hh:mm a').format(parsed);
}
