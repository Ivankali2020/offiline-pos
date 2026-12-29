import 'package:abpos/models/order_return_product.dart';

class OrderReturn {
  final int? id;
  final String invoiceNumber;
  final int orderId;
  final int sellerId;
  final double totalRefundAmount;
  final String? restockingDecision;
  final String? paymentSlip;

  /// How the customer got the money back. Null for returns from before this was
  /// saved. A new return without one gets the method of its order.
  final int? paymentId;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final List<OrderReturnProduct>? returnProducts;
  
  // For UI display
  final String? originalInvoiceNumber;
  final String? customerName;

  /// How many pieces came back, and how many of them went back to the stock.
  final int quantity;
  final int restockedQuantity;

  OrderReturn({
    this.id,
    required this.invoiceNumber,
    required this.orderId,
    required this.sellerId,
    this.totalRefundAmount = 0.0,
    this.restockingDecision,
    this.paymentSlip,
    this.paymentId,
    this.createdAt,
    this.updatedAt,
    this.returnProducts,
    this.originalInvoiceNumber,
    this.customerName,
    this.quantity = 0,
    this.restockedQuantity = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'invoice_number': invoiceNumber,
      'order_id': orderId,
      'seller_id': sellerId,
      'total_refund_amount': totalRefundAmount,
      'restocking_decision': restockingDecision,
      'payment_slip': paymentSlip,
      'payment_id': paymentId,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  factory OrderReturn.fromMap(Map<String, dynamic> map, {List<OrderReturnProduct>? returnProducts}) {
    return OrderReturn(
      id: map['id'],
      invoiceNumber: map['invoice_number'],
      orderId: map['order_id'],
      sellerId: map['seller_id'],
      totalRefundAmount: double.tryParse(map['total_refund_amount'].toString()) ?? 0.0,
      restockingDecision: map['restocking_decision'],
      paymentSlip: map['payment_slip'],
      paymentId: map['payment_id'],
      createdAt: map['created_at'] != null ? DateTime.tryParse(map['created_at']) : null,
      updatedAt: map['updated_at'] != null ? DateTime.tryParse(map['updated_at']) : null,
      originalInvoiceNumber: map['original_invoice_number'],
      customerName: map['customer_name'],
      quantity: (map['quantity'] as num?)?.toInt() ?? 0,
      restockedQuantity: (map['restocked_quantity'] as num?)?.toInt() ?? 0,
      returnProducts: returnProducts,
    );
  }
}
