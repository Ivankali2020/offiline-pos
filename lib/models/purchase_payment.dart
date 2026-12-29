/// Money paid for a purchase after it was saved.
class PurchasePayment {
  final int? id;
  final int purchaseId;
  final double amount;

  /// How it was paid. Null for payments from before this was saved.
  final int? paymentId;
  final String? createdAt;

  PurchasePayment({
    this.id,
    required this.purchaseId,
    required this.amount,
    this.paymentId,
    this.createdAt,
  });

  factory PurchasePayment.fromMap(Map<String, Object?> map) {
    return PurchasePayment(
      id: map['id'] as int?,
      purchaseId: map['purchase_id'] as int,
      amount: (map['amount'] as num).toDouble(),
      paymentId: map['payment_id'] as int?,
      createdAt: map['created_at'] as String?,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'purchase_id': purchaseId,
      'amount': amount,
      'payment_id': paymentId,
      'created_at': createdAt,
    };
  }
}
