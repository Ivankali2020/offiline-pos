import 'package:get/get.dart';
import 'package:abpos/data/repositories/order_repository.dart';
import 'package:abpos/models/order.dart';
import 'package:abpos/models/order_product.dart';

import 'package:abpos/controllers/cash_register_controller.dart';
import 'package:abpos/controllers/dashboard_controller.dart';
import 'package:abpos/controllers/order_list_controller.dart';
import 'package:abpos/controllers/product_controller.dart';

/// The Orders tab, and saving sales.
class OrderController extends OrderListController {
  final OrderRepository _repository = OrderRepository();

  Future<Order?> findOrder(int id) => _repository.findById(id);

  Future<List<OrderProduct>> getOrderProducts(int orderId) async {
    return _repository.findProductsByOrderId(orderId);
  }

  Future<Order> saveOrderWithProducts(
    Order order,
    List<OrderProduct> products,
  ) async {
    final orderId = await _repository.saveOrderWithProducts(order, products);
    // Not awaited, like the others: the sale is saved, so the receipt can open.
    reload();

    // Refresh Dashboard if it exists
    if (Get.isRegistered<DashboardController>()) {
      Get.find<DashboardController>().loadMetrics();
    }

    if (Get.isRegistered<ProductController>()) {
      Get.find<ProductController>().loadProducts();
    }
    if (Get.isRegistered<CashRegisterController>()) {
      Get.find<CashRegisterController>().load();
    }

    return Order(
      id: orderId,
      invoiceNumber: order.invoiceNumber,
      sellerId: order.sellerId,
      customerName: order.customerName,
      customerPhone: order.customerPhone,
      status: order.status,
      subTotal: order.subTotal,
      deliveryFees: order.deliveryFees,
      totalPrice: order.totalPrice,
      paymentId: order.paymentId,
      paymentAccountId: order.paymentAccountId,
      tax: order.tax,
      taxPrice: order.taxPrice,
      givenAmount: order.givenAmount,
      changeAmount: order.changeAmount,
      note: order.note,
      imagePath: order.imagePath,
      createdAt: order.createdAt,
      updatedAt: order.updatedAt,
    );
  }

  Future<Order> checkout(
    List<OrderProduct> products, {
    required String customerName,
    required String customerPhone,
    required double subTotal,
    required double deliveryFees,
    required double totalPrice,
    required double tax,
    required double taxPrice,
    required double givenAmount,
    required double changeAmount,
    required int paymentId,
    int? paymentAccountId,
    String? note,
    String? imagePath,
    DateTime? saleDate,
  }) async {
    final now = DateTime.now();
    final order = Order(
      invoiceNumber: createInvoiceNumber(),
      sellerId: 1,
      customerName: customerName,
      customerPhone: customerPhone,
      status: 'completed',
      subTotal: subTotal,
      deliveryFees: deliveryFees,
      totalPrice: totalPrice,
      paymentId: paymentId,
      paymentAccountId: paymentAccountId,
      tax: tax,
      taxPrice: taxPrice,
      givenAmount: givenAmount,
      changeAmount: changeAmount,
      note: note,
      imagePath: imagePath,
      createdAt: (saleDate ?? now).toIso8601String(),
      updatedAt: now.toIso8601String(),
    );
    return saveOrderWithProducts(order, products);
  }

  String createInvoiceNumber() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return 'INV-$timestamp';
  }
}
