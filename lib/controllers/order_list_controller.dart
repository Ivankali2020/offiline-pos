import 'package:abpos/controllers/paged_controller.dart';
import 'package:abpos/data/repositories/order_filter.dart';
import 'package:abpos/data/repositories/order_repository.dart';

/// A list of orders. The Orders tab has its own in `OrderController`; the page
/// that picks an order for a return uses this one, with another search.
class OrderListController extends PagedController<OrderEntry, OrderTotals> {
  OrderListController({this.onlyReturnable = false});

  /// Leaves out orders of which everything came back.
  final bool onlyReturnable;

  final OrderRepository _repository = OrderRepository();

  @override
  Future<List<OrderEntry>> findPage(
    OrderFilter filter, {
    required int limit,
    int offset = 0,
  }) => _repository.findPage(
    filter,
    limit: limit,
    offset: offset,
    onlyReturnable: onlyReturnable,
  );

  @override
  Future<Map<String, OrderTotals>> findTotals(OrderFilter filter) =>
      _repository.findTotals(filter, onlyReturnable: onlyReturnable);
}
