import 'package:flutter/material.dart';

/// Reads `#FF0000`. Null when [code] is not a colour.
Color? parseColorCode(String? code) {
  final hex = code?.trim().replaceFirst('#', '') ?? '';
  final value = hex.length == 6 ? int.tryParse('FF$hex', radix: 16) : null;
  return value == null ? null : Color(value);
}

/// Writes `#FF0000`.
String formatColorCode(Color color) {
  final value = color.toARGB32() & 0xFFFFFF;
  return '#${value.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}
