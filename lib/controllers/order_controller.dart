import 'package:get/get.dart';
import 'package:abpos/data/repositories/order_repository.dart';
import 'package:abpos/models/order.dart';
import 'package:abpos/models/order_product.dart';
import 'package:abpos/utils/date_range.dart';

import 'package:abpos/controllers/dashboard_controller.dart';
import 'package:abpos/controllers/product_controller.dart';

class OrderController extends GetxController {
  final OrderRepository _repository = OrderRepository();
  final RxList<Order> orders = <Order>[].obs;
  final RxMap<int, OrderSummary> _summaries = <int, OrderSummary>{}.obs;
  final RxString searchQuery = ''.obs;
  final Rx<DateRange> dateRange = DateRange.all.obs;

  @override
  void onInit() {
    super.onInit();
    loadOrders();
  }

  Future<void> loadOrders() async {
    final items = await _repository.findAll();
    _summaries.assignAll(await _repository.findSummaries());
    dateRange.value = dateRange.value.upToDate;
    orders.assignAll(items);
  }

  OrderSummary summaryOf(Order order) =>
      _summaries[order.id] ?? const OrderSummary();

  List<Order> get filteredOrders {
    final query = searchQuery.value.trim().toLowerCase();
    bool matches(String? value) =>
        value?.toLowerCase().contains(query) ?? false;
    final range = dateRange.value;

    return orders.where((order) {
      return range.contains(DateTime.tryParse(order.createdAt ?? '')) &&
          (query.isEmpty ||
              matches(order.invoiceNumber) ||
              matches(order.customerName) ||
              matches(order.customerPhone) ||
              matches(summaryOf(order).items));
    }).toList();
  }

  Future<List<OrderProduct>> getOrderProducts(int orderId) async {
    return _repository.findProductsByOrderId(orderId);
  }

  void addOrder(Order order) {
    orders.add(order);
  }

  Future<Order> saveOrderWithProducts(
    Order order,
    List<OrderProduct> products,
  ) async {
    final orderId = await _repository.saveOrderWithProducts(order, products);
    await loadOrders();

    // Refresh Dashboard if it exists
    if (Get.isRegistered<DashboardController>()) {
      Get.find<DashboardController>().loadMetrics();
    }

    if (Get.isRegistered<ProductController>()) {
      Get.find<ProductController>().loadProducts();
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
    int? paymentId,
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
      paymentId: paymentId ?? 1,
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
