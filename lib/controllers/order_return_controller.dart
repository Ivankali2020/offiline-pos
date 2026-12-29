import 'package:abpos/data/repositories/order_return_repository.dart';
import 'package:abpos/models/order.dart';
import 'package:abpos/models/order_return.dart';
import 'package:abpos/models/order_return_product.dart';
import 'package:abpos/models/refund_terms.dart';
import 'package:abpos/services/app_refresh_service.dart';
import 'package:abpos/utils/date_range.dart';
import 'package:get/get.dart';

class OrderReturnController extends GetxController {
  final OrderReturnRepository _repository = OrderReturnRepository();

  final RxList<OrderReturn> returns = <OrderReturn>[].obs;
  final RxBool isLoading = true.obs;
  final RxString searchQuery = ''.obs;
  final Rx<DateRange> dateRange = DateRange.all.obs;

  @override
  void onInit() {
    super.onInit();
    loadReturns();
  }

  List<OrderReturn> get filteredReturns {
    final query = searchQuery.value.trim().toLowerCase();
    bool matches(String? value) =>
        value?.toLowerCase().contains(query) ?? false;
    final range = dateRange.value;

    return returns.where((item) {
      return range.contains(item.createdAt) &&
          (query.isEmpty ||
              matches(item.invoiceNumber) ||
              matches(item.originalInvoiceNumber) ||
              matches(item.customerName));
    }).toList();
  }

  Future<void> loadReturns() async {
    try {
      returns.assignAll(await _repository.getOrderReturns());
    } finally {
      isLoading.value = false;
    }
  }

  Future<OrderReturn?> getReturnDetail(int id) =>
      _repository.getOrderReturn(id);

  Future<RefundTerms> getRefundTerms(int orderId) =>
      _repository.findRefundTerms(orderId);

  /// Takes the return back: the order gets its amounts again, and restocked
  /// products leave the stock.
  Future<void> deleteReturn(int id) async {
    await _repository.deleteOrderReturn(id);
    await AppRefreshService.refreshAll();
  }

  /// [paymentId] is how the customer gets the money back.
  Future<OrderReturn> createReturn(
    Order order,
    List<OrderReturnProduct> products, {
    int? paymentId,
  }) async {
    final result = await _repository.createOrderReturn(
      OrderReturn(
        invoiceNumber: 'RET-${order.invoiceNumber}',
        orderId: order.id!,
        sellerId: order.sellerId,
        paymentId: paymentId,
      ),
      products,
    );
    await AppRefreshService.refreshAll();
    return result;
  }
}
