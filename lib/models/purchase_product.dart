import 'package:abpos/models/product_unit.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:get/get.dart';

/// What is typed in for one line of a purchase. The quantity and the prices are
/// for [unit], which is null for a product without units. The expiry date, as
/// `yyyy-MM-dd`, and the batch number are only asked for with batch stock.
typedef PurchaseLine = ({
  ProductUnit? unit,
  int quantity,
  double costPrice,
  double sellPrice,
  String? expiredDate,
  String? batchNumber,
});

class PurchaseProduct {
  final int? id;
  final int purchaseId;
  final int productId;
  final int? variantId;

  /// What is added to the stock, in base units.
  final int quantity;

  /// The price of one [purchaseUnitId], as on the invoice.
  final double costPrice;
  final double? sellPrice;
  final double totalCost;

  /// The unit and the quantity on the invoice, `5` and `Box`. Both are null for
  /// a product without units.
  final int? purchaseUnitId;
  final int? purchaseQty;
  final String? batchNumber;
  final String? expiredDate;
  final String? createdAt;
  final String? updatedAt;
  final String? productName;
  final String? variantName;
  final String? unitName;
  final String? baseUnitName;

  PurchaseProduct({
    this.id,
    required this.purchaseId,
    required this.productId,
    this.variantId,
    required this.quantity,
    required this.costPrice,
    this.sellPrice,
    required this.totalCost,
    this.purchaseUnitId,
    this.purchaseQty,
    this.batchNumber,
    this.expiredDate,
    this.createdAt,
    this.updatedAt,
    this.productName,
    this.variantName,
    this.unitName,
    this.baseUnitName,
  });

  /// The quantity on the invoice: 5 for 5 boxes, however many tablets they hold.
  int get invoiceQuantity => purchaseQty ?? quantity;

  /// Whether the invoice counts in a unit bigger than the stock does.
  bool get isInBiggerUnit => invoiceQuantity != quantity;

  /// `T-shirt`, or `T-shirt · Red` for a variant.
  String get label {
    final variant = variantName?.trim() ?? '';
    final product = productName ?? '#$productId';
    return variant.isEmpty ? product : '$product · $variant';
  }

  /// `Expires 31 Mar 2099 · Batch number A12`, or null without both.
  String? get batchLabel {
    final expiry = DateTime.tryParse(expiredDate ?? '');
    final texts = [
      if (expiry != null) 'expires_on'.trParams({'date': formatDate(expiry)}),
      if (batchNumber case final number?) '${'batch_number'.tr} $number',
    ];
    return texts.isEmpty ? null : texts.join(' · ');
  }

  factory PurchaseProduct.fromMap(Map<String, Object?> map) {
    return PurchaseProduct(
      id: map['id'] as int?,
      purchaseId: map['purchase_id'] as int,
      productId: map['product_id'] as int,
      variantId: map['variant_id'] as int?,
      quantity: map['quantity'] as int,
      costPrice: (map['cost_price'] as num).toDouble(),
      sellPrice: (map['sell_price'] as num?)?.toDouble(),
      totalCost: (map['total_cost'] as num).toDouble(),
      purchaseUnitId: map['purchase_unit_id'] as int?,
      purchaseQty: map['purchase_qty'] as int?,
      batchNumber: map['batch_number'] as String?,
      expiredDate: map['expired_date'] as String?,
      createdAt: map['created_at'] as String?,
      updatedAt: map['updated_at'] as String?,
      productName: map['product_name'] as String?,
      variantName: map['variant_name'] as String?,
      unitName: map['unit_name'] as String?,
      baseUnitName: map['base_unit_name'] as String?,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'purchase_id': purchaseId,
      'product_id': productId,
      'variant_id': variantId,
      'quantity': quantity,
      'cost_price': costPrice,
      'sell_price': sellPrice ?? 0,
      'total_cost': totalCost,
      'purchase_unit_id': purchaseUnitId,
      'purchase_qty': purchaseQty,
      'batch_number': batchNumber,
      'expired_date': expiredDate,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}
