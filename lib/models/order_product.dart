import 'dart:convert';

class OrderProduct {
  final int? id;
  final int orderId;
  final int productId;
  final int? variantId;
  final List<dynamic>? attributes;
  final double price;
  final double discountPrice;
  final double discount;
  final int quantity;
  final double profit;
  final double originalBuyPrice;
  final double originalPrice;
  final double totalRefundedAmount;

  /// The unit it was sold in, or null for a product without units. [quantity]
  /// and the prices are for this unit.
  final String? unitName;

  /// How many base units were in one of [unitName] at the time of the sale.
  final double conversionRate;
  final String? createdAt;
  final String? updatedAt;

  // Joined/Display fields (non-persisted in OrderProduct table directly usually,
  // but kept here for UI convenience)
  final String? productName;
  final String? variantName;

  /// The number and the time of its order. Only the list of sold items has them.
  final String? invoiceNumber;
  final String? orderedAt;

  /// `AAA Shirt (Red)`
  String get label {
    final name = productName?.trim() ?? '-';
    final variant = variantName?.trim() ?? '';
    return variant.isEmpty ? name : '$name ($variant)';
  }

  /// What [quantity] is in the stock.
  int get baseQuantity => (quantity * conversionRate).round();

  /// The part of its price that was paid: below 1 when the order had a
  /// discount. Only the list of sold items has it.
  final double paidShare;

  /// Its share of the discount of the order.
  double get orderDiscount => price * quantity * (1 - paidShare);
  double get total => price * quantity - orderDiscount;

  /// The stored [profit] ignores the discount of the order.
  double get netProfit => profit - orderDiscount;

  OrderProduct({
    this.id,
    required this.orderId,
    required this.productId,
    this.variantId,
    this.attributes,
    required this.price,
    required this.discountPrice,
    required this.discount,
    required this.quantity,
    required this.profit,
    required this.originalBuyPrice,
    required this.originalPrice,
    required this.totalRefundedAmount,
    this.unitName,
    this.conversionRate = 1,
    this.createdAt,
    this.updatedAt,
    this.productName,
    this.variantName,
    this.invoiceNumber,
    this.orderedAt,
    this.paidShare = 1,
  });

  /// The same line of a cart with another quantity.
  OrderProduct withQuantity(int quantity) => OrderProduct(
    id: id,
    orderId: orderId,
    productId: productId,
    variantId: variantId,
    attributes: attributes,
    price: price,
    discountPrice: discountPrice,
    discount: discount,
    quantity: quantity,
    profit: (price - originalBuyPrice) * quantity,
    originalBuyPrice: originalBuyPrice,
    originalPrice: originalPrice,
    totalRefundedAmount: totalRefundedAmount,
    unitName: unitName,
    conversionRate: conversionRate,
    createdAt: createdAt,
    updatedAt: DateTime.now().toIso8601String(),
    productName: productName,
    variantName: variantName,
    invoiceNumber: invoiceNumber,
    orderedAt: orderedAt,
    paidShare: paidShare,
  );

  /// This line of a cart as one line of a sale, with the prices of the batches it
  /// is taken from.
  OrderProduct soldAt({
    required double price,
    required double buyPrice,
    required int quantity,
  }) => OrderProduct(
    orderId: orderId,
    productId: productId,
    variantId: variantId,
    attributes: attributes,
    price: price,
    discountPrice: price,
    discount: discount,
    quantity: quantity,
    profit: (price - buyPrice) * quantity,
    originalBuyPrice: buyPrice,
    originalPrice: price,
    totalRefundedAmount: totalRefundedAmount,
    unitName: unitName,
    conversionRate: conversionRate,
    createdAt: createdAt,
    updatedAt: updatedAt,
    productName: productName,
    variantName: variantName,
  );

  factory OrderProduct.fromMap(Map<String, Object?> map) {
    return OrderProduct(
      id: map['id'] as int?,
      orderId: map['order_id'] as int,
      productId: map['product_id'] as int,
      variantId: map['variant_id'] as int?,
      attributes: _parseAttributes(map['attributes']),
      price: (map['price'] as num).toDouble(),
      discountPrice: (map['discount_price'] as num).toDouble(),
      discount: (map['discount'] as num).toDouble(),
      quantity: map['quantity'] as int,
      profit: (map['profit'] as num).toDouble(),
      originalBuyPrice: (map['original_buy_price'] as num).toDouble(),
      originalPrice: (map['original_price'] as num).toDouble(),
      totalRefundedAmount: (map['total_refunded_amount'] as num).toDouble(),
      unitName: map['unit_name'] as String?,
      conversionRate: (map['conversion_rate'] as num?)?.toDouble() ?? 1,
      createdAt: map['created_at'] as String?,
      updatedAt: map['updated_at'] as String?,
      productName: map['product_name'] as String?,
      variantName: map['variant_name'] as String?,
      invoiceNumber: map['invoice_number'] as String?,
      orderedAt: map['ordered_at'] as String?,
      paidShare: (map['paid_share'] as num?)?.toDouble() ?? 1,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'order_id': orderId,
      'product_id': productId,
      'variant_id': variantId,
      'attributes': attributes != null ? jsonEncode(attributes) : null,
      'price': price,
      'discount_price': discountPrice,
      'discount': discount,
      'quantity': quantity,
      'profit': profit,
      'original_buy_price': originalBuyPrice,
      'original_price': originalPrice,
      'total_refunded_amount': totalRefundedAmount,
      'unit_name': unitName,
      'conversion_rate': conversionRate,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  static List<dynamic>? _parseAttributes(Object? value) {
    if (value == null) return null;
    if (value is String) {
      if (value.trim().isEmpty) return null;
      try {
        final decoded = jsonDecode(value);
        if (decoded is List) return decoded;
      } catch (_) {}
    } else if (value is List) {
      return value;
    }
    return null;
  }
}
