import 'package:abpos/models/order.dart';
import 'package:abpos/models/order_product.dart';
import 'package:abpos/services/receipt_builder.dart';
import 'package:flutter_test/flutter_test.dart';

Order _order({required double total, double delivery = 0, double tax = 0}) =>
    Order(
      invoiceNumber: 'INV-1',
      sellerId: 1,
      status: 'completed',
      subTotal: 15500,
      deliveryFees: delivery,
      totalPrice: total,
      tax: 0,
      taxPrice: tax,
      givenAmount: 20000,
      changeAmount: 0,
    );

OrderProduct _item({double refunded = 0}) => OrderProduct(
  orderId: 1,
  productId: 1,
  price: 15500,
  discountPrice: 15500,
  discount: 0,
  quantity: 1,
  profit: 0,
  originalBuyPrice: 0,
  originalPrice: 15500,
  totalRefundedAmount: refunded,
);

void main() {
  test('is 0 for a sale without a discount', () {
    expect(orderDiscount(_order(total: 15500), [_item()]), 0);
  });

  test('leaves out the delivery fee and the tax', () {
    final order = _order(total: 17750, delivery: 2000, tax: 750);
    expect(orderDiscount(order, [_item()]), 500);
  });

  test('does not count a refund as a discount', () {
    final items = [_item(refunded: 3000), _item(refunded: 1000)];
    expect(orderDiscount(_order(total: 11000), items), 500);
    expect(orderDiscount(_order(total: 11500), items), 0);
  });
}
