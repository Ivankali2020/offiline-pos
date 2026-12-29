/// Why the stock changed. [value] is what the database stores.
enum StockMovementType {
  opening('opening'),
  purchase('purchase'),
  sale('sale'),
  orderReturn('return'),
  returnDeleted('return_deleted'),
  adjust('adjust'),
  csvImport('import'),
  expired('expired');

  const StockMovementType(this.value);

  final String value;

  static StockMovementType of(String value) =>
      values.firstWhere((type) => type.value == value, orElse: () => adjust);
}

/// One change of the stock of a product or of one of its variants.
class StockMovement {
  const StockMovement({
    required this.id,
    required this.productId,
    this.variantId,
    required this.type,
    required this.quantity,
    required this.stockAfter,
    required this.createdAt,
    this.orderId,
    this.purchaseId,
    this.invoiceNumber,
    this.variantName,
    this.expiredDate,
  });

  final int id;
  final int productId;
  final int? variantId;
  final StockMovementType type;

  /// In base units: above 0 for what came in, below 0 for what went out.
  final int quantity;
  final int stockAfter;
  final String createdAt;

  // Read with the movement, not stored in it.
  final int? orderId;
  final int? purchaseId;

  /// The number of its order or purchase.
  final String? invoiceNumber;
  final String? variantName;

  /// The expiry date of its batch.
  final String? expiredDate;

  factory StockMovement.fromMap(Map<String, Object?> map) {
    return StockMovement(
      id: map['id'] as int,
      productId: map['product_id'] as int,
      variantId: map['variant_id'] as int?,
      type: StockMovementType.of(map['type'] as String),
      quantity: map['quantity'] as int,
      stockAfter: map['stock_after'] as int,
      createdAt: map['created_at'] as String,
      orderId: map['order_id'] as int?,
      purchaseId: map['purchase_id'] as int?,
      invoiceNumber: map['invoice_number'] as String?,
      variantName: map['variant_name'] as String?,
      expiredDate: map['expired_date'] as String?,
    );
  }
}
