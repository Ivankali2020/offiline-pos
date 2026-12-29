import 'package:abpos/controllers/paged_controller.dart';
import 'package:abpos/data/repositories/order_filter.dart';
import 'package:abpos/data/repositories/stock_movement_repository.dart';
import 'package:abpos/models/stock_movement.dart';
import 'package:get/get.dart';

/// The movements that belong together in the filter of the page.
enum StockMovementGroup {
  all(StockMovementType.values),
  sales([StockMovementType.sale]),
  purchases([StockMovementType.purchase]),
  returns([StockMovementType.orderReturn, StockMovementType.returnDeleted]),
  changes([
    StockMovementType.opening,
    StockMovementType.adjust,
    StockMovementType.csvImport,
    StockMovementType.expired,
  ]);

  const StockMovementGroup(this.types);

  final List<StockMovementType> types;

  String get label => switch (this) {
    all => 'all'.tr,
    sales => 'movement_sales'.tr,
    purchases => 'purchases'.tr,
    returns => 'movement_returns'.tr,
    changes => 'movement_changes'.tr,
  };
}

/// Every change of the stock of one product. Its page registers it, so the list
/// is only loaded while it is open.
class StockMovementController
    extends PagedController<StockMovement, StockTotals> {
  StockMovementController(this.productId);

  final int productId;
  final StockMovementRepository _repository = StockMovementRepository();
  final Rx<StockMovementGroup> _group = StockMovementGroup.all.obs;
  final RxnInt _variantId = RxnInt();

  StockMovementGroup get group => _group.value;

  /// Null shows all variants.
  int? get variantId => _variantId.value;

  Future<void> showGroup(StockMovementGroup group) {
    _group.value = group;
    return _startAgain();
  }

  Future<void> showVariant(int? id) {
    _variantId.value = id;
    return _startAgain();
  }

  /// [shownFilter] only knows the dates, so without this the new rows would
  /// count as more of the old ones.
  Future<void> _startAgain() {
    shownFilter.value = null;
    return reload();
  }

  StockMovementScope get _scope =>
      (productId: productId, variantId: variantId, types: group.types);

  @override
  Future<List<StockMovement>> findPage(
    OrderFilter filter, {
    required int limit,
    int offset = 0,
  }) => _repository.findPage(_scope, filter, limit: limit, offset: offset);

  @override
  Future<Map<String, StockTotals>> findTotals(OrderFilter filter) =>
      _repository.findTotals(_scope, filter);
}
