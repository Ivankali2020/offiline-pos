/// One way to count and sell a product, for example 1 Strip = 10 Tablet.
class ProductUnit {
  final int? id;
  final int productId;
  final int unitId;

  /// How many base units are in one of this unit. 1 for the base unit itself.
  final double conversionRate;

  /// The price of one of this unit.
  final double sellingPrice;
  final String? barcode;
  final String? createdAt;
  final String? updatedAt;

  // Joined field
  final String? unitName;

  ProductUnit({
    this.id,
    required this.productId,
    required this.unitId,
    required this.conversionRate,
    required this.sellingPrice,
    this.barcode,
    this.createdAt,
    this.updatedAt,
    this.unitName,
  });

  /// The base unit has no row in `product_units`. Its price, stock and barcode
  /// are those of the product.
  bool get isBase => conversionRate == 1;

  String get name => unitName?.trim() ?? '';

  /// How many of this unit [stock] base units fill.
  int countIn(num stock) => (stock / conversionRate).floor();

  ProductUnit withPrice(double sellingPrice) => ProductUnit(
    id: id,
    productId: productId,
    unitId: unitId,
    conversionRate: conversionRate,
    sellingPrice: sellingPrice,
    barcode: barcode,
    createdAt: createdAt,
    updatedAt: updatedAt,
    unitName: unitName,
  );

  factory ProductUnit.fromMap(Map<String, Object?> map) {
    return ProductUnit(
      id: map['id'] as int?,
      productId: map['product_id'] as int,
      unitId: map['unit_id'] as int,
      conversionRate: (map['conversion_rate'] as num).toDouble(),
      sellingPrice: (map['selling_price'] as num).toDouble(),
      barcode: map['barcode'] as String?,
      createdAt: map['created_at'] as String?,
      updatedAt: map['updated_at'] as String?,
      unitName: map['unit_name'] as String?,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'product_id': productId,
      'unit_id': unitId,
      'conversion_rate': conversionRate,
      'selling_price': sellingPrice,
      'barcode': barcode,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}
