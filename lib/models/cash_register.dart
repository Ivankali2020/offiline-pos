/// One opening of the cash register, from the count in the morning to the count
/// in the evening.
class CashRegister {
  const CashRegister({
    required this.id,
    required this.openedAt,
    required this.openingAmount,
    this.openedBy,
    this.closedAt,
    this.expectedAmount,
    this.countedAmount,
    this.keptAmount,
    this.closedBy,
    this.note,
  });

  final int id;
  final String openedAt;

  /// The cash in the drawer before the first sale.
  final double openingAmount;
  final String? openedBy;

  /// Null while it is open, like everything that is only known after the count.
  final String? closedAt;
  final double? expectedAmount;
  final double? countedAmount;

  /// What stays in the drawer for the next opening.
  final double? keptAmount;
  final String? closedBy;
  final String? note;

  bool get isOpen => closedAt == null;

  /// Below 0 when money is missing.
  double get difference => (countedAmount ?? 0) - (expectedAmount ?? 0);

  factory CashRegister.fromMap(Map<String, Object?> map) {
    double? amount(String column) => (map[column] as num?)?.toDouble();

    return CashRegister(
      id: map['id'] as int,
      openedAt: map['opened_at'] as String,
      openingAmount: amount('opening_amount')!,
      openedBy: map['opened_by'] as String?,
      closedAt: map['closed_at'] as String?,
      expectedAmount: amount('expected_amount'),
      countedAmount: amount('counted_amount'),
      keptAmount: amount('kept_amount'),
      closedBy: map['closed_by'] as String?,
      note: map['note'] as String?,
    );
  }
}
