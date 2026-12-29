import 'package:abpos/utils/formatters.dart';

/// Which expiry dates are near on a day. Use one for a whole list: it compares
/// the dates as text, because parsing thousands of them would block the screen.
class ExpiryCheck {
  ExpiryCheck(DateTime today)
    : _today = formatDateInput(today),
      _later = formatDateInput(
        DateTime(today.year, today.month, today.day + _nearDays + 1),
      );

  static const _nearDays = 30;

  final String _today;

  /// The first day that is not near.
  final String _later;

  /// It is still good on the day itself.
  bool isExpired(String? date) => date != null && date.compareTo(_today) < 0;

  /// Whether it expires soon or is expired.
  bool isNear(String? date) => date != null && date.compareTo(_later) < 0;
}
