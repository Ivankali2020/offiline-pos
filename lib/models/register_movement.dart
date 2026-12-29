/// Why money moved. [value] is what the database stores.
enum RegisterMovementType {
  sale('sale'),
  refund('refund'),
  expense('expense'),
  purchase('purchase'),
  cashIn('cash_in'),
  cashOut('cash_out');

  const RegisterMovementType(this.value);

  final String value;

  static RegisterMovementType of(String value) =>
      values.firstWhere((type) => type.value == value);
}

/// Money that came in or went out while a register was open.
class RegisterMovement {
  const RegisterMovement({
    required this.id,
    required this.registerId,
    required this.type,
    this.paymentId,
    required this.isCash,
    required this.amount,
    this.note,
    this.orderId,
    this.purchaseId,
    this.invoiceNumber,
    required this.createdAt,
  });

  final int id;
  final int registerId;
  final RegisterMovementType type;
  final int? paymentId;

  /// Whether it changes what is in the drawer.
  final bool isCash;

  /// Above 0 for what came in, below 0 for what went out.
  final double amount;

  /// What was typed in for cash in or out, or the description of an expense.
  final String? note;
  final int? orderId;
  final int? purchaseId;

  /// The number of its order or purchase.
  final String? invoiceNumber;
  final String createdAt;

  factory RegisterMovement.fromMap(Map<String, Object?> map) {
    return RegisterMovement(
      id: map['id'] as int,
      registerId: map['register_id'] as int,
      type: RegisterMovementType.of(map['type'] as String),
      paymentId: map['payment_id'] as int?,
      isCash: map['is_cash'] == 1,
      amount: (map['amount'] as num).toDouble(),
      note: (map['note'] ?? map['expense_note']) as String?,
      orderId: map['order_id'] as int?,
      purchaseId: map['purchase_id'] as int?,
      invoiceNumber: map['invoice_number'] as String?,
      createdAt: map['created_at'] as String,
    );
  }
}

/// What moved in a register with one payment method for one reason.
typedef RegisterTotal = ({
  RegisterMovementType type,
  int? paymentId,
  bool isCash,
  double amount,
});
