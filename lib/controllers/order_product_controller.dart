import 'package:abpos/controllers/paged_controller.dart';
import 'package:abpos/data/repositories/order_filter.dart';
import 'package:abpos/data/repositories/order_product_repository.dart';
import 'package:abpos/models/order_product.dart';

/// Every product that was sold. Its page registers it, so the list is only
/// loaded while it is open.
class OrderProductController extends PagedController<OrderProduct, SoldTotals> {
  final OrderProductRepository _repository = OrderProductRepository();

  @override
  Future<List<OrderProduct>> findPage(
    OrderFilter filter, {
    required int limit,
    int offset = 0,
  }) => _repository.findPage(filter, limit: limit, offset: offset);

  @override
  Future<Map<String, SoldTotals>> findTotals(OrderFilter filter) =>
      _repository.findTotals(filter);
}
