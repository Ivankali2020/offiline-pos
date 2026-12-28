import 'package:abpos/data/repositories/order_product_repository.dart';
import 'package:abpos/models/order_product.dart';
import 'package:abpos/utils/date_range.dart';
import 'package:get/get.dart';

/// Every product that was sold. Its page registers it, so the long list is only
/// loaded while it is open.
class OrderProductController extends GetxController {
  final OrderProductRepository _repository = OrderProductRepository();
  final RxList<OrderProduct> orderProducts = <OrderProduct>[].obs;
  final RxBool isLoading = true.obs;
  final RxString searchQuery = ''.obs;
  final Rx<DateRange> dateRange = DateRange.all.obs;

  @override
  void onInit() {
    super.onInit();
    loadOrderProducts();
  }

  Future<void> loadOrderProducts() async {
    try {
      orderProducts.assignAll(await _repository.findAll());
    } finally {
      isLoading.value = false;
    }
  }

  List<OrderProduct> get filteredOrderProducts {
    final query = searchQuery.value.trim().toLowerCase();
    final range = dateRange.value;

    return orderProducts.where((item) {
      return range.contains(DateTime.tryParse(item.orderedAt ?? '')) &&
          (query.isEmpty ||
              item.label.toLowerCase().contains(query) ||
              (item.invoiceNumber ?? '').toLowerCase().contains(query));
    }).toList();
  }
}
