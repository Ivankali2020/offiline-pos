import 'package:abpos/controllers/dashboard_controller.dart';
import 'package:get/get.dart';
import 'package:abpos/data/repositories/product_repository.dart';
import 'package:abpos/data/repositories/product_unit_repository.dart';
import 'package:abpos/data/repositories/variant_repository.dart';
import 'package:abpos/models/product.dart';
import 'package:abpos/models/product_attribute_selection.dart';
import 'package:abpos/models/product_unit.dart';
import 'package:abpos/models/variant.dart';
import 'package:abpos/utils/formatters.dart';

enum StockFilter {
  all,
  low,
  out;

  String get label => switch (this) {
    all => 'all'.tr,
    low => 'low_stock'.tr,
    out => 'out_of_stock'.tr,
  };
}

class ProductController extends GetxController {
  final ProductRepository _repository = ProductRepository();
  final VariantRepository _variantRepository = VariantRepository();
  final ProductUnitRepository _unitRepository = ProductUnitRepository();
  final RxList<Product> products = <Product>[].obs;
  final RxMap<int, List<Variant>> _variantsByProduct =
      <int, List<Variant>>{}.obs;
  final RxMap<int, List<ProductUnit>> _unitsByProduct =
      <int, List<ProductUnit>>{}.obs;
  final RxBool isLoading = true.obs;
  final RxString searchQuery = ''.obs;

  // Filter states
  final RxnInt selectedBrandId = RxnInt();
  final RxnInt selectedCategoryId = RxnInt();
  final Rx<StockFilter> stockFilter = StockFilter.all.obs;

  @override
  void onInit() {
    super.onInit();
    loadProducts();
  }

  Future<void> loadProducts() async {
    try {
      final items = await _repository.findAll();
      final grouped = <int, List<Variant>>{};
      for (final variant in await _variantRepository.findAll()) {
        grouped.putIfAbsent(variant.productId, () => []).add(variant);
      }

      final units = <int, List<ProductUnit>>{};
      for (final unit in await _unitRepository.findAll()) {
        units.putIfAbsent(unit.productId, () => []).add(unit);
      }

      // The products last: their list is what the pages rebuild on.
      _variantsByProduct.assignAll(grouped);
      _unitsByProduct.assignAll(units);
      products.value = items;
    } finally {
      isLoading.value = false;
    }
  }

  List<Variant> variantsOf(int? productId) {
    if (productId == null) return const [];
    return _variantsByProduct[productId] ?? const [];
  }

  /// The units [product] is sold in, smallest first, so the first one is the
  /// base unit. Empty for a product without units.
  List<ProductUnit> unitsOf(Product product) {
    final baseId = product.baseUnitId;
    if (baseId == null || product.hasVariant) return const [];
    return [
      ProductUnit(
        productId: product.id!,
        unitId: baseId,
        unitName: product.baseUnitName,
        conversionRate: 1,
        sellingPrice: product.sellPrice,
        barcode: product.sku,
      ),
      ...biggerUnitsOf(product.id),
    ];
  }

  /// The stored units next to the base unit, also when variants hide them.
  List<ProductUnit> biggerUnitsOf(int? productId) {
    if (productId == null) return const [];
    return _unitsByProduct[productId] ?? const [];
  }

  /// [availableStock] in the biggest units that fit: `2 Box, 3 Strip, 5 Tablet`.
  String stockLabel(Product product) =>
      formatStock(availableStock(product), unitsOf(product));

  /// Stock that can be sold. Products with variants keep it on the variants;
  /// their own `stockQuantity` is not used.
  int availableStock(Product product) {
    if (!product.hasVariant) return product.stockQuantity;
    return variantsOf(
      product.id,
    ).fold(0, (sum, variant) => sum + variant.stockQuantity);
  }

  int countStock(StockFilter filter) =>
      products.where((product) => _matchesStock(product, filter)).length;

  bool _matchesStock(Product product, StockFilter filter) {
    if (filter == StockFilter.all) return true;
    final stock = availableStock(product);
    return filter == StockFilter.out
        ? stock <= 0
        : stock > 0 && stock <= product.stockThreshold;
  }

  /// Stock behind one cart line, or null when it is no longer in the catalog.
  int? stockForLine(int productId, int? variantId) {
    if (variantId != null) {
      return variantsOf(
        productId,
      ).firstWhereOrNull((v) => v.id == variantId)?.stockQuantity;
    }
    return products.firstWhereOrNull((p) => p.id == productId)?.stockQuantity;
  }

  Future<int> insertProduct(Product product) async {
    final id = await _repository.insert(product);
    await loadProducts();
    _refreshDashboard();
    return id;
  }

  Future<void> updateProduct(Product product) async {
    await _repository.update(product);
    await loadProducts();
    _refreshDashboard();
  }

  Future<void> deleteProduct(int id) async {
    await _repository.delete(id);
    await loadProducts();
    _refreshDashboard();
  }

  void _refreshDashboard() {
    if (Get.isRegistered<DashboardController>()) {
      Get.find<DashboardController>().loadMetrics();
    }
  }

  Future<void> refreshProducts() async {
    await loadProducts();
  }

  Future<List<ProductAttributeSelection>> loadAttributeSelections(
    int productId,
  ) {
    return _repository.findAttributeSelections(productId);
  }

  Future<void> saveAttributeSelections(
    int productId,
    List<ProductAttributeSelection> selections,
  ) {
    return _repository.replaceAttributeSelections(productId, selections);
  }

  void resetFilters() {
    selectedBrandId.value = null;
    selectedCategoryId.value = null;
    stockFilter.value = StockFilter.all;
    searchQuery.value = '';
  }

  /// Products whose name or SKU, or the SKU of a variant or the barcode of a
  /// unit, contains [query].
  /// Ignores the filters of the product list.
  List<Product> searchProducts(String query) {
    final text = query.trim().toLowerCase();
    return products.where((product) => _matchesText(product, text)).toList();
  }

  bool _matchesText(Product product, String text) {
    bool contains(String? value) =>
        value?.toLowerCase().contains(text) ?? false;

    return text.isEmpty ||
        contains(product.name) ||
        contains(product.sku) ||
        (product.hasVariant
            ? variantsOf(product.id).any((variant) => contains(variant.sku))
            : unitsOf(product).any((unit) => contains(unit.barcode)));
  }

  /// The selling price, or the lowest and highest one of the variants.
  String priceLabel(Product product) =>
      _priceRange(product, product.sellPrice, (variant) => variant.sellPrice);

  /// Like [priceLabel], for the buying price.
  String costLabel(Product product) =>
      _priceRange(product, product.buyPrice, (variant) => variant.buyPrice);

  String _priceRange(
    Product product,
    double ownPrice,
    double Function(Variant variant) priceOf,
  ) {
    final prices = product.hasVariant
        ? variantsOf(product.id).map(priceOf).toList()
        : <double>[];
    if (prices.isEmpty) return formatMoney(ownPrice);

    prices.sort();
    return prices.first == prices.last
        ? formatMoney(prices.first)
        : '${formatNumber(prices.first)} - ${formatMoney(prices.last)}';
  }

  List<Product> get filteredProducts {
    final query = searchQuery.value.trim().toLowerCase();

    return products.where((product) {
      final matchesSearch = _matchesText(product, query);

      // Brand filter
      bool matchesBrand =
          selectedBrandId.value == null ||
          product.brandId == selectedBrandId.value;

      // Category filter
      bool matchesCategory =
          selectedCategoryId.value == null ||
          product.categoryId == selectedCategoryId.value;

      // Stock filter
      bool matchesStock = _matchesStock(product, stockFilter.value);

      return matchesSearch && matchesBrand && matchesCategory && matchesStock;
    }).toList();
  }
}
