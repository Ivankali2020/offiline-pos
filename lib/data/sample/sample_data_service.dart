import 'dart:math';

import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/data/repositories/attribute_repository.dart';
import 'package:abpos/data/repositories/brand_repository.dart';
import 'package:abpos/data/repositories/category_repository.dart';
import 'package:abpos/data/repositories/expense_category_repository.dart';
import 'package:abpos/data/repositories/expense_repository.dart';
import 'package:abpos/data/repositories/order_repository.dart';
import 'package:abpos/data/repositories/order_return_repository.dart';
import 'package:abpos/data/repositories/payment_repository.dart';
import 'package:abpos/data/repositories/product_repository.dart';
import 'package:abpos/data/repositories/product_unit_repository.dart';
import 'package:abpos/data/repositories/purchase_repository.dart';
import 'package:abpos/data/repositories/supplier_repository.dart';
import 'package:abpos/data/repositories/unit_repository.dart';
import 'package:abpos/data/repositories/variant_repository.dart';
import 'package:abpos/data/sample/sample_shops.dart';
import 'package:abpos/models/attribute.dart';
import 'package:abpos/models/attribute_value.dart';
import 'package:abpos/models/brand.dart';
import 'package:abpos/models/category.dart';
import 'package:abpos/models/expense.dart';
import 'package:abpos/models/expense_category.dart';
import 'package:abpos/models/order.dart';
import 'package:abpos/models/order_product.dart';
import 'package:abpos/models/order_return.dart';
import 'package:abpos/models/order_return_product.dart';
import 'package:abpos/models/payment.dart';
import 'package:abpos/models/payment_account.dart';
import 'package:abpos/models/product.dart';
import 'package:abpos/models/product_attribute_selection.dart';
import 'package:abpos/models/product_unit.dart';
import 'package:abpos/models/purchase.dart';
import 'package:abpos/models/purchase_payment.dart';
import 'package:abpos/models/purchase_product.dart';
import 'package:abpos/models/supplier.dart';
import 'package:abpos/models/unit.dart';
import 'package:abpos/models/variant.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

/// Sample data was asked for in a shop that already has data.
class ShopNotEmptyException implements Exception {
  const ShopNotEmptyException();
}

/// [option] is a unit or a variant of the product, the first one being the
/// base unit. A product with fewer of them uses its last one.
class _Line {
  const _Line(this.product, this.quantity, [this.option = 0]);

  final int product;
  final int quantity;
  final int option;
}

class _Sale {
  const _Sale(
    this.daysAgo,
    this.lines, {
    this.payment = _cash,
    this.customer,
    this.hasDiscount = false,
    this.hasDelivery = false,
    this.returned,
  });

  final int daysAgo;
  final List<_Line> lines;
  final String payment;
  final int? customer;
  final bool hasDiscount;
  final bool hasDelivery;

  /// One of the first line was brought back.
  final ({String reason, bool isRestocked})? returned;
}

const _cash = 'Cash';
const _kbzPay = 'KBZPay';
const _wavePay = 'WavePay';

const _sales = [
  _Sale(20, [_Line(0, 2, 1), _Line(3, 1)]),
  _Sale(18, [_Line(5, 2)], payment: _kbzPay, customer: 1),
  _Sale(15, [_Line(1, 2), _Line(2, 1)]),
  _Sale(13, [_Line(0, 1), _Line(4, 1)]),
  _Sale(11, [_Line(3, 2), _Line(2, 1, 1)], payment: _wavePay),
  _Sale(
    9,
    [_Line(0, 1, 1), _Line(1, 1, 1)],
    hasDiscount: true,
    returned: (reason: 'sample_reason_too_many', isRestocked: true),
  ),
  _Sale(7, [_Line(5, 1)]),
  _Sale(
    5,
    [_Line(0, 1, 2), _Line(2, 1)],
    payment: _kbzPay,
    customer: 2,
    hasDelivery: true,
  ),
  _Sale(
    3,
    [_Line(3, 1), _Line(1, 1)],
    returned: (reason: 'sample_reason_damaged', isRestocked: false),
  ),
  _Sale(1, [_Line(0, 2), _Line(4, 1)]),
  _Sale(0, [_Line(1, 1), _Line(0, 1, 1)]),
  _Sale(
    0,
    [_Line(2, 2), _Line(4, 1), _Line(5, 1)],
    payment: _kbzPay,
    customer: 1,
  ),
];

/// Small enough that each shop makes a profit, also in the Overview, which
/// counts capital as a cost.
const _expenses =
    <
      ({int daysAgo, String type, String category, double amount, String? note})
    >[
      (
        daysAgo: 19,
        type: 'expense',
        category: 'sample_transport',
        amount: 1000,
        note: null,
      ),
      (
        daysAgo: 18,
        type: 'capital',
        category: 'sample_equipment',
        amount: 5000,
        note: 'sample_calculator',
      ),
      (
        daysAgo: 16,
        type: 'expense',
        category: 'sample_supplies',
        amount: 1500,
        note: 'sample_bags',
      ),
      (
        daysAgo: 8,
        type: 'expense',
        category: 'sample_electricity',
        amount: 3000,
        note: null,
      ),
      (
        daysAgo: 4,
        type: 'expense',
        category: 'sample_transport',
        amount: 1000,
        note: null,
      ),
      (
        daysAgo: 2,
        type: 'drawing',
        category: 'sample_owner',
        amount: 3000,
        note: 'sample_own_use',
      ),
    ];

/// Fills an empty shop with a few products and three weeks of sales, returns,
/// purchases and expenses. Everything is saved through the repositories, so
/// the stock and the money follow the same rules as real records. The names
/// are in the language of the app.
class SampleDataService {
  Future<bool> isShopEmpty() async {
    final db = await DBProvider.instance.database;
    for (final table in ['products', 'orders', 'purchases', 'expanses']) {
      if ((await db.query(table, limit: 1)).isNotEmpty) return false;
    }
    return true;
  }

  /// Throws a [ShopNotEmptyException] before anything is saved when the shop
  /// has data.
  Future<void> create(SampleShop shop, {DateTime? now}) async {
    if (!await isShopEmpty()) throw const ShopNotEmptyException();
    await _SampleWriter(shop, now ?? DateTime.now()).write();
  }
}

/// One way to sell or buy a stored product, with the prices of it.
typedef _Option = ({
  int productId,
  int? variantId,
  int? unitId,
  String? unitName,
  int size,
  double buyPrice,
  double sellPrice,
});

class _SampleWriter {
  _SampleWriter(this.shop, this.now);

  static const _sellerId = 1;
  static const _lowStockLimit = 3;

  final SampleShop shop;
  final DateTime now;

  /// When everything that does not happen on a day of its own was created.
  late final String _opened = _time(21, 0).toIso8601String();

  /// The options of each product of the [shop], in its order.
  final _options = <List<_Option>>[];

  /// The ids of the payment methods, by name, with their accounts.
  final _payments = <String, ({int id, int? accountId})>{};

  Future<void> write() async {
    final suppliers = [
      for (final number in [1, 2]) await _addSupplier(number),
    ];
    await _addProducts();
    await _addPayments();
    await _addPurchases(suppliers);
    await _addSales();
    await _addExpenses();
  }

  /// A time at which a shop is open. Today it is a little before [now].
  DateTime _time(int daysAgo, int index) {
    if (daysAgo > 0) {
      return DateTime(
        now.year,
        now.month,
        now.day - daysAgo,
        9 + index % 9,
        index * 17 % 60,
      );
    }
    final today = DateTime(now.year, now.month, now.day);
    final time = now.subtract(Duration(minutes: 5 * (_sales.length - index)));
    return time.isBefore(today) ? today : time;
  }

  Future<int> _addSupplier(int number) {
    return SupplierRepository().insert(
      Supplier(
        name: 'sample_supplier_$number'.tr,
        phone: '09 000 000 00$number',
        createdAt: _opened,
        updatedAt: _opened,
      ),
    );
  }

  Future<void> _addProducts() async {
    final units = {
      for (final unit in await UnitRepository().findAll())
        unit.name.toLowerCase(): unit.id!,
    };
    final brands = {
      for (final brand in await BrandRepository().findAll())
        brand.name: brand.id!,
    };
    final categories = {
      for (final category in await CategoryRepository().findAll())
        category.name: category.id!,
    };
    final selections = await _addAttributes();

    Future<int> unitId(String name) async =>
        units[name.toLowerCase()] ??= await UnitRepository().insert(
          Unit(name: name, createdAt: _opened, updatedAt: _opened),
        );

    for (final product in shop.products) {
      final category = product.category.tr;
      final brand = product.brand;
      final baseUnit = product.baseUnit;
      final baseUnitId = baseUnit == null ? null : await unitId(baseUnit);
      final expiresInDays = product.expiresInDays;

      final id = await ProductRepository().insert(
        Product(
          sellerId: _sellerId,
          name: product.name.tr,
          categoryId: categories[category] ??= await CategoryRepository()
              .insert(
                Category(
                  sellerId: _sellerId,
                  name: category,
                  isSubCategory: false,
                  createdAt: _opened,
                  updatedAt: _opened,
                ),
              ),
          brandId: brand == null
              ? null
              : brands[brand] ??= await BrandRepository().insert(
                  Brand(
                    sellerId: _sellerId,
                    name: brand,
                    createdAt: _opened,
                    updatedAt: _opened,
                  ),
                ),
          stockQuantity: product.stock,
          stockThreshold: _lowStockLimit,
          buyPrice: product.buyPrice,
          sellPrice: product.sellPrice,
          hasVariant: product.variants.isNotEmpty,
          isActive: true,
          expiredDate: expiresInDays == null
              ? null
              : formatDateInput(
                  DateTime(now.year, now.month, now.day + expiresInDays),
                ),
          baseUnitId: baseUnitId,
          createdAt: _opened,
          updatedAt: _opened,
        ),
      );

      await ProductUnitRepository().replaceForProduct(id, [
        for (final unit in product.units)
          ProductUnit(
            productId: id,
            unitId: await unitId(unit.name),
            conversionRate: unit.size.toDouble(),
            sellingPrice: unit.price,
          ),
      ]);
      await VariantRepository().syncForProduct(id, [
        for (final variant in product.variants)
          Variant(
            productId: id,
            name: variant.name,
            stockQuantity: variant.stock,
            buyPrice: variant.buyPrice,
            sellPrice: variant.sellPrice,
          ),
      ]);
      await ProductRepository().replaceAttributeSelections(id, [
        for (final MapEntry(:key, :value) in product.attributes.entries)
          selections[(key, value)]!,
      ]);

      _options.add([
        if (product.variants.isEmpty)
          (
            productId: id,
            variantId: null,
            unitId: baseUnitId,
            unitName: baseUnit,
            size: 1,
            buyPrice: product.buyPrice,
            sellPrice: product.sellPrice,
          ),
        for (final unit in product.units)
          (
            productId: id,
            variantId: null,
            unitId: await unitId(unit.name),
            unitName: unit.name,
            size: unit.size,
            buyPrice: product.buyPrice * unit.size,
            sellPrice: unit.price,
          ),
        for (final variant in await VariantRepository().findByProductId(id))
          (
            productId: id,
            variantId: variant.id,
            unitId: null,
            unitName: null,
            size: 1,
            buyPrice: variant.buyPrice,
            sellPrice: variant.sellPrice,
          ),
      ]);
    }
  }

  /// Saves the attributes that the products use. Returns what to store on a
  /// product, by the untranslated name and value.
  Future<Map<(String, String), ProductAttributeSelection>>
  _addAttributes() async {
    final used = <String, Set<String>>{};
    for (final product in shop.products) {
      for (final MapEntry(:key, :value) in product.attributes.entries) {
        used.putIfAbsent(key, () => {}).add(value);
      }
    }

    final repository = AttributeRepository();
    final selections = <(String, String), ProductAttributeSelection>{};
    for (final MapEntry(key: name, value: values) in used.entries) {
      Future<Attribute?> find() async => (await repository.findAll())
          .firstWhereOrNull((attribute) => attribute.name == name.tr);

      final old = await find();
      final oldValues = old == null
          ? const <AttributeValue>[]
          : await repository.findValuesByAttributeId(old.id!);
      await repository.save(
        old ??
            Attribute(
              sellerId: _sellerId,
              name: name.tr,
              type: Attribute.textType,
              createdAt: _opened,
              updatedAt: _opened,
            ),
        values: [
          for (final value in values)
            if (!oldValues.any((old) => old.value == value.tr))
              AttributeValue(
                // Set when the attribute is saved.
                attributeId: 0,
                value: value.tr,
                createdAt: _opened,
                updatedAt: _opened,
              ),
        ],
        removedValueIds: const [],
      );

      final id = (await find())!.id!;
      final stored = await repository.findValuesByAttributeId(id);
      for (final value in values) {
        selections[(name, value)] = ProductAttributeSelection(
          // Set when it is saved on a product.
          productId: 0,
          attributeId: id,
          attributeValueId: stored
              .firstWhere((other) => other.value == value.tr)
              .id!,
        );
      }
    }
    return selections;
  }

  Future<void> _addPayments() async {
    final repository = PaymentRepository();
    final old = await repository.findPayments();

    for (final (index, name) in [_cash, _kbzPay, _wavePay].indexed) {
      final id =
          old.firstWhereOrNull((payment) => payment.name == name)?.id ??
          await repository.insertPayment(
            Payment(
              name: name,
              isPublished: true,
              createdAt: _opened,
              updatedAt: _opened,
            ),
          );
      final accountId = name == _cash
          ? null
          : await repository.insertAccount(
              PaymentAccount(
                paymentId: id,
                number: '09 000 000 01$index',
                name: shop.name.tr,
                createdAt: _opened,
                updatedAt: _opened,
              ),
            );
      _payments[name] = (id: id, accountId: accountId);
    }
  }

  /// One purchase that is in stock and partly paid, and one that waits, with
  /// the products that are running out.
  Future<void> _addPurchases(List<int> suppliers) async {
    final repository = PurchaseRepository();

    final received = await _addPurchase(_time(10, 0), suppliers.first, const [
      _Line(0, 2, 2),
      _Line(1, 5, 1),
    ], paidShare: 0.5);
    await repository.completePurchase(received.id);
    final paid = _time(6, 1).toIso8601String();
    await repository.addPayment(
      PurchasePayment(
        purchaseId: received.id,
        amount: _roundTo100(received.total * 0.25),
        createdAt: paid,
      ),
    );

    await _addPurchase(_time(1, 2), suppliers.last, const [
      _Line(5, 20),
      _Line(4, 10),
    ]);
  }

  Future<({int id, double total})> _addPurchase(
    DateTime time,
    int supplierId,
    List<_Line> lines, {
    double paidShare = 0,
  }) async {
    final created = time.toIso8601String();
    final products = [
      for (final line in lines)
        if (_optionOf(line) case final option)
          PurchaseProduct(
            // Set when the purchase is saved.
            purchaseId: 0,
            productId: option.productId,
            variantId: option.variantId,
            quantity: line.quantity * option.size,
            costPrice: option.buyPrice,
            sellPrice: option.sellPrice,
            totalCost: option.buyPrice * line.quantity,
            purchaseUnitId: option.unitId,
            purchaseQty: option.unitId == null ? null : line.quantity,
            createdAt: created,
            updatedAt: created,
          ),
    ];
    final total = products.fold(0.0, (sum, item) => sum + item.totalCost);
    final paid = _roundTo100(total * paidShare);
    final id = await PurchaseRepository().savePurchaseWithProducts(
      Purchase(
        invoiceNumber: 'PUR-${DateFormat('yyyyMMddHHmmss').format(time)}',
        sellerId: _sellerId,
        supplierId: supplierId,
        totalAmount: total,
        paidAmount: paid,
        dueAmount: total - paid,
        status: 'pending',
        createdAt: created,
        updatedAt: created,
      ),
      products,
    );
    return (id: id, total: total);
  }

  Future<void> _addSales() async {
    for (final (index, sale) in _sales.indexed) {
      final time = _time(sale.daysAgo, index);
      final order = _order(sale, time, index);
      final id = await OrderRepository().saveOrderWithProducts(order, [
        for (final line in sale.lines) _orderLine(line, order.createdAt!),
      ]);

      if (sale.returned case (:final reason, :final isRestocked)) {
        final lines = await OrderRepository().findProductsByOrderId(id);
        await OrderReturnRepository().createOrderReturn(
          OrderReturn(
            invoiceNumber: 'RET-${order.invoiceNumber}',
            orderId: id,
            sellerId: _sellerId,
          ),
          [
            OrderReturnProduct(
              // Set when the return is saved.
              orderReturnId: 0,
              orderProductId: lines.first.id!,
              quantity: 1,
              individualReason: reason.tr,
              isRestocked: isRestocked,
            ),
          ],
        );
      }
    }
  }

  Order _order(_Sale sale, DateTime time, int index) {
    final customer = sale.customer;
    final payment = _payments[sale.payment]!;
    final subTotal = sale.lines.fold(
      0.0,
      (sum, line) => sum + _optionOf(line).sellPrice * line.quantity,
    );
    final discount = sale.hasDiscount ? subTotal * 0.1 : 0;
    final deliveryFees = sale.hasDelivery ? 2000.0 : 0.0;
    final total = subTotal - discount + deliveryFees;
    // Cash is given in whole notes of 1,000.
    final given = sale.payment == _cash
        ? (total / 1000).ceil() * 1000.0
        : total;

    return Order(
      // Just after midnight, two sales can have the same time.
      invoiceNumber: 'INV-${time.millisecondsSinceEpoch + index}',
      sellerId: _sellerId,
      customerName: customer == null ? null : 'sample_customer_$customer'.tr,
      customerPhone: customer == null ? null : '09 000 000 10$customer',
      status: 'completed',
      subTotal: subTotal,
      deliveryFees: deliveryFees,
      totalPrice: total,
      paymentId: payment.id,
      paymentAccountId: payment.accountId,
      tax: 0,
      taxPrice: 0,
      givenAmount: given,
      changeAmount: given - total,
      createdAt: time.toIso8601String(),
      updatedAt: time.toIso8601String(),
    );
  }

  OrderProduct _orderLine(_Line line, String created) {
    final option = _optionOf(line);
    return OrderProduct(
      // Set when the order is saved.
      orderId: 0,
      productId: option.productId,
      variantId: option.variantId,
      price: option.sellPrice,
      discountPrice: option.sellPrice,
      discount: 0,
      quantity: line.quantity,
      profit: (option.sellPrice - option.buyPrice) * line.quantity,
      originalBuyPrice: option.buyPrice,
      originalPrice: option.sellPrice,
      totalRefundedAmount: 0,
      unitName: option.unitName,
      conversionRate: option.size.toDouble(),
      createdAt: created,
      updatedAt: created,
    );
  }

  Future<void> _addExpenses() async {
    final categories = {
      for (final category in await ExpenseCategoryRepository().findAll())
        category.name: category.id!,
    };
    for (final (index, expense) in _expenses.indexed) {
      final created = _time(expense.daysAgo, index).toIso8601String();
      final category = expense.category.tr;
      await ExpenseRepository().insert(
        Expense(
          categoryId: categories[category] ??= await ExpenseCategoryRepository()
              .insert(
                ExpenseCategory(
                  name: category,
                  createdAt: _opened,
                  updatedAt: _opened,
                ),
              ),
          amount: expense.amount,
          description: expense.note?.tr,
          paymentMethod: _cash,
          transactionType: expense.type,
          createdAt: created,
          updatedAt: created,
        ),
      );
    }
  }

  _Option _optionOf(_Line line) {
    final options = _options[line.product];
    return options[min(line.option, options.length - 1)];
  }

  static double _roundTo100(double amount) => (amount / 100).round() * 100.0;
}
