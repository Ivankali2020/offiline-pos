import 'package:abpos/models/product_unit.dart';
import 'package:abpos/models/variant.dart';

/// A product filled in the way one kind of shop would do it. It has [units],
/// [variants] or neither, like a real product. The words are translation keys.
class ProductGuideExample {
  const ProductGuideExample({
    required this.shop,
    required this.product,
    required this.reason,
    this.stock = 0,
    this.buyPrice = 0,
    this.sellPrice = 0,
    this.attribute,
    this.baseUnit,
    this.units = const [],
    this.variants = const [],
  });

  final String shop;
  final String product;

  /// Why this shop sells it with units, with variants or with one price.
  final String reason;

  // Of one base unit. Variants have their own.
  final int stock;
  final double buyPrice;
  final double sellPrice;
  final ({String name, String value})? attribute;

  final String? baseUnit;

  /// The units bigger than [baseUnit].
  final List<ProductUnit> units;
  final List<Variant> variants;

  static final all = [
    ProductGuideExample(
      shop: 'guide_pharmacy',
      product: 'Biogesic 500 mg',
      reason: 'guide_pharmacy_reason',
      stock: 200,
      buyPrice: 100,
      sellPrice: 150,
      attribute: (name: 'guide_strength', value: '500 mg'),
      baseUnit: 'Tablet',
      units: [_unit('Strip', 10, 1300), _unit('Box', 100, 12000)],
    ),
    ProductGuideExample(
      shop: 'guide_grocery',
      product: 'guide_cola',
      reason: 'guide_grocery_reason',
      stock: 48,
      buyPrice: 900,
      sellPrice: 1200,
      baseUnit: 'Can',
      units: [_unit('Case', 24, 27000)],
    ),
    ProductGuideExample(
      shop: 'guide_clothes',
      product: 'guide_tshirt',
      reason: 'guide_clothes_reason',
      variants: [
        _variant('M', stock: 12, buy: 5000, sell: 8000),
        _variant('L', stock: 8, buy: 5000, sell: 8000),
        _variant('XL', stock: 5, buy: 5500, sell: 9000),
      ],
    ),
    ProductGuideExample(
      shop: 'guide_phones',
      product: 'guide_phone',
      reason: 'guide_phones_reason',
      variants: [
        _variant('128 GB', stock: 5, buy: 450000, sell: 500000),
        _variant('256 GB', stock: 3, buy: 540000, sell: 600000),
      ],
    ),
    const ProductGuideExample(
      shop: 'guide_cosmetics',
      product: 'guide_cream',
      reason: 'guide_cosmetics_reason',
      stock: 30,
      buyPrice: 4000,
      sellPrice: 5500,
      attribute: (name: 'guide_size', value: '50 ml'),
    ),
    ProductGuideExample(
      shop: 'guide_hardware',
      product: 'guide_wire',
      reason: 'guide_hardware_reason',
      stock: 300,
      buyPrice: 600,
      sellPrice: 800,
      baseUnit: 'Metre',
      units: [_unit('Roll', 100, 70000)],
    ),
  ];
}

// Never stored, so the ids do not matter.
ProductUnit _unit(String name, double size, double price) => ProductUnit(
  productId: 0,
  unitId: 0,
  unitName: name,
  conversionRate: size,
  sellingPrice: price,
);

Variant _variant(
  String name, {
  required int stock,
  required double buy,
  required double sell,
}) => Variant(
  productId: 0,
  name: name,
  stockQuantity: stock,
  buyPrice: buy,
  sellPrice: sell,
);
