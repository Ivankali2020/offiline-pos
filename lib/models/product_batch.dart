import 'package:abpos/models/order_product.dart';
import 'package:abpos/utils/formatters.dart';

/// Pieces of a product that came in together, with their own expiry date and
/// prices. Like the stock, everything counts the base unit.
class ProductBatch {
  const ProductBatch({
    required this.id,
    required this.productId,
    this.variantId,
    this.batchNumber,
    this.expiredDate,
    required this.receivedAt,
    required this.quantityIn,
    required this.quantityLeft,
    required this.buyPrice,
    required this.sellPrice,
    this.unitPrices = const {},
  });

  final int id;
  final int productId;
  final int? variantId;
  final String? batchNumber;

  /// As `yyyy-MM-dd`.
  final String? expiredDate;
  final String receivedAt;
  final int quantityIn;
  final int quantityLeft;
  final double buyPrice;
  final double sellPrice;

  /// The price of each unit bigger than the base unit, by the name of the unit.
  final Map<String, double> unitPrices;

  /// It can still be sold on its expiry date.
  bool isExpired(DateTime today) =>
      expiredDate != null && expiredDate!.compareTo(formatDateInput(today)) < 0;

  /// What one unit of [line] costs from this batch. A unit that was added to the
  /// product later has no price here, so the one of the line counts.
  double priceOf(OrderProduct line) => line.conversionRate == 1
      ? sellPrice
      : unitPrices[line.unitName] ?? line.price;

  factory ProductBatch.fromMap(
    Map<String, Object?> map, {
    Map<String, double> unitPrices = const {},
  }) {
    return ProductBatch(
      id: map['id'] as int,
      productId: map['product_id'] as int,
      variantId: map['variant_id'] as int?,
      batchNumber: map['batch_number'] as String?,
      expiredDate: map['expired_date'] as String?,
      receivedAt: map['received_at'] as String,
      quantityIn: map['quantity_in'] as int,
      quantityLeft: map['quantity_left'] as int,
      buyPrice: (map['buy_price'] as num).toDouble(),
      sellPrice: (map['sell_price'] as num).toDouble(),
      unitPrices: unitPrices,
    );
  }
}
