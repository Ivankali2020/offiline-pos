/// Money paid for a purchase after it was saved.
class PurchasePayment {
  final int? id;
  final int purchaseId;
  final double amount;
  final String? createdAt;

  PurchasePayment({
    this.id,
    required this.purchaseId,
    required this.amount,
    this.createdAt,
  });

  factory PurchasePayment.fromMap(Map<String, Object?> map) {
    return PurchasePayment(
      id: map['id'] as int?,
      purchaseId: map['purchase_id'] as int,
      amount: (map['amount'] as num).toDouble(),
      createdAt: map['created_at'] as String?,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'purchase_id': purchaseId,
      'amount': amount,
      'created_at': createdAt,
    };
  }
}
