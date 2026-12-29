import 'package:abpos/models/order_product.dart';
import 'package:abpos/models/product_batch.dart';

/// A line of a sale, and how many pieces it takes from each batch by the id of
/// the batch.
typedef SoldPart = ({OrderProduct line, Map<int, int> takes});

/// The sale lines of a cart with batch stock.
class BatchSplit {
  const BatchSplit(this.parts, {required this.isComplete});

  /// The sale lines of each cart line: one for each price.
  final List<List<SoldPart>> parts;

  /// Whether there was enough stock for every line.
  final bool isComplete;

  double get total => parts
      .expand((parts) => parts)
      .fold(0, (sum, part) => sum + part.line.price * part.line.quantity);
}

/// Takes the [lines] of a cart from the batches, in their order.
///
/// [batchesOf] gives the batches of a product or variant in the order they are
/// sold in. Batches that expired before [today] are not sold. One unit, such as
/// a strip, has the price of the first batch it is taken from. The cost of a
/// sale line is the average of its pieces, so that the profit is exact.
BatchSplit splitByBatch(
  List<OrderProduct> lines,
  Iterable<ProductBatch> Function(int productId, int? variantId) batchesOf, {
  required DateTime today,
}) {
  // Lines of one product in different units take from the same batches.
  final left = <int, int>{};
  final parts = <List<SoldPart>>[];
  var isComplete = true;

  for (final line in lines) {
    final batches = [
      for (final batch in batchesOf(line.productId, line.variantId))
        if (!batch.isExpired(today)) batch,
    ];
    final byPrice =
        <double, ({int quantity, double cost, Map<int, int> takes})>{};

    for (var unit = 0; unit < line.quantity; unit++) {
      // Rounded like `OrderProduct.baseQuantity`.
      var needed =
          ((unit + 1) * line.conversionRate).round() -
          (unit * line.conversionRate).round();
      double? price;
      var cost = 0.0;
      final takes = <int, int>{};

      for (final batch in batches) {
        if (needed == 0) break;
        final available = left[batch.id] ?? batch.quantityLeft;
        final taken = available < needed ? available : needed;
        if (taken <= 0) continue;
        left[batch.id] = available - taken;
        takes[batch.id] = taken;
        cost += taken * batch.buyPrice;
        price ??= batch.priceOf(line);
        needed -= taken;
      }
      if (needed > 0) {
        isComplete = false;
        cost += needed * line.originalBuyPrice / line.conversionRate;
      }

      price ??= line.price;
      final old = byPrice[price];
      byPrice[price] = (
        quantity: (old?.quantity ?? 0) + 1,
        cost: (old?.cost ?? 0) + cost,
        takes: {
          ...?old?.takes,
          for (final MapEntry(key: id, value: taken) in takes.entries)
            id: (old?.takes[id] ?? 0) + taken,
        },
      );
    }

    parts.add([
      for (final MapEntry(key: price, value: part) in byPrice.entries)
        (
          line: line.soldAt(
            price: price,
            buyPrice: part.cost / part.quantity,
            quantity: part.quantity,
          ),
          takes: part.takes,
        ),
    ]);
  }
  return BatchSplit(parts, isComplete: isComplete);
}
