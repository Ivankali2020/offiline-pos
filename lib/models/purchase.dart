class Purchase {
  final int? id;
  final String invoiceNumber;
  final int sellerId;
  final int? supplierId;
  final double totalAmount;
  final double paidAmount;
  final double dueAmount;
  final String status;
  final String? note;

  /// How the amount was paid that was paid when the purchase was saved. Null when
  /// nothing was, and for purchases from before this was saved.
  final int? paymentId;
  final String? createdAt;
  final String? updatedAt;

  // Read with the purchase, not stored in it.
  final String? supplierName;
  final int totalQuantity;

  Purchase({
    this.id,
    required this.invoiceNumber,
    required this.sellerId,
    this.supplierId,
    required this.totalAmount,
    required this.paidAmount,
    required this.dueAmount,
    required this.status,
    this.note,
    this.paymentId,
    this.createdAt,
    this.updatedAt,
    this.supplierName,
    this.totalQuantity = 0,
  });

  /// Whether its products were added to the stock.
  bool get isCompleted => status.trim().toLowerCase() == 'completed';

  factory Purchase.fromMap(Map<String, Object?> map) {
    return Purchase(
      id: map['id'] as int?,
      invoiceNumber: map['invoice_number'] as String,
      sellerId: map['seller_id'] as int,
      supplierId: map['supplier_id'] as int?,
      totalAmount: (map['total_amount'] as num).toDouble(),
      paidAmount: (map['paid_amount'] as num).toDouble(),
      dueAmount: (map['due_amount'] as num).toDouble(),
      status: map['status'] as String,
      note: map['note'] as String?,
      paymentId: map['payment_id'] as int?,
      createdAt: map['created_at'] as String?,
      updatedAt: map['updated_at'] as String?,
      supplierName: map['supplier_name'] as String?,
      totalQuantity: (map['total_quantity'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'invoice_number': invoiceNumber,
      'seller_id': sellerId,
      'supplier_id': supplierId,
      'total_amount': totalAmount,
      'paid_amount': paidAmount,
      'due_amount': dueAmount,
      'status': status,
      'note': note,
      'payment_id': paymentId,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}
