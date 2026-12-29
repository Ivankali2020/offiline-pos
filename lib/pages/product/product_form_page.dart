import 'package:abpos/controllers/brand_controller.dart';
import 'package:abpos/controllers/category_controller.dart';
import 'package:abpos/controllers/product_controller.dart';
import 'package:abpos/controllers/unit_controller.dart';
import 'package:abpos/data/repositories/product_unit_repository.dart';
import 'package:abpos/data/repositories/variant_repository.dart';
import 'package:abpos/models/brand.dart';
import 'package:abpos/models/category.dart';
import 'package:abpos/models/product.dart';
import 'package:abpos/models/product_attribute_selection.dart';
import 'package:abpos/models/product_unit.dart';
import 'package:abpos/models/unit.dart';
import 'package:abpos/models/variant.dart';
import 'package:abpos/pages/product/attribute_fields.dart';
import 'package:abpos/pages/product/batch_section.dart';
import 'package:abpos/pages/product/product_units_section.dart';
import 'package:abpos/pages/product/variant_form.dart';
import 'package:abpos/pages/product/variant_row.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/utils/validators.dart';
import 'package:abpos/widgets/app_bottom_action_bar.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_guide.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:abpos/widgets/app_loading.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/confirm_action.dart';
import 'package:abpos/widgets/form/add_button.dart';
import 'package:abpos/widgets/form/barcode_scanner_button.dart';
import 'package:abpos/widgets/form/custom_date_field.dart';
import 'package:abpos/widgets/form/custom_nav_selector.dart';
import 'package:abpos/widgets/form/custom_text_field.dart';
import 'package:abpos/widgets/form/supplier_field.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Adds a product, or edits the [Product] given as route argument.
class ProductFormPage extends StatefulWidget {
  const ProductFormPage({super.key});

  @override
  State<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  static const _number = TextInputType.numberWithOptions(decimal: true);

  final _formKey = GlobalKey<FormState>();
  final _controller = Get.find<ProductController>();
  final _variantRepository = VariantRepository();
  final _unitRepository = ProductUnitRepository();

  /// The product as it is stored, or null for a new one.
  final _stored = Get.arguments as Product?;

  late final _name = TextEditingController(text: _stored?.name);
  late final _sku = TextEditingController(text: _stored?.sku);
  late final _stock = TextEditingController(
    text: '${_stored?.stockQuantity ?? 0}',
  );
  late final _lowStockLimit = TextEditingController(
    text: '${_stored?.stockThreshold ?? 0}',
  );
  late final _buyPrice = TextEditingController(
    text: _stored == null ? '' : formatForInput(_stored.buyPrice),
  );
  late final _sellPrice = TextEditingController(
    text: _stored == null ? '' : formatForInput(_stored.sellPrice),
  );
  late final _expiry = TextEditingController(text: _stored?.expiredDate);
  late final _description = TextEditingController(
    text: plainText(_stored?.description),
  );

  // Kept as ids, so that a name that is not loaded yet cannot be lost.
  late int? _brandId = _stored?.brandId;
  late int? _categoryId = _stored?.categoryId;
  late int? _supplierId = _stored?.supplierId;

  late bool _hasVariant = _stored?.hasVariant ?? false;
  late final List<Variant> _variants = [..._controller.variantsOf(_stored?.id)];
  final List<AttributeDraft> _attributes = [];

  late int? _baseUnitId = _stored?.baseUnitId;
  late List<ProductUnit> _units = _controller.biggerUnitsOf(_stored?.id);
  BaseUnitBlock? _baseUnitBlock;

  /// Saving is not possible before the attributes are here, because it would
  /// remove them.
  late bool _isLoading = _stored != null;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = _stored?.id;
    if (id == null) return;
    final drafts = await AttributeDraft.load([
      for (final item in await _controller.loadAttributeSelections(id))
        (attributeId: item.attributeId, valueId: item.attributeValueId),
    ]);
    final block = await _unitRepository.findBaseUnitBlock(id);
    if (!mounted) return;
    setState(() {
      _attributes.addAll(drafts);
      _baseUnitBlock = block;
      _isLoading = false;
    });
  }

  @override
  void dispose() {
    for (final field in [
      _name,
      _sku,
      _stock,
      _lowStockLimit,
      _buyPrice,
      _sellPrice,
      _expiry,
      _description,
    ]) {
      field.dispose();
    }
    super.dispose();
  }

  Unit? get _baseUnit => Get.find<UnitController>().units.firstWhereOrNull(
    (unit) => unit.id == _baseUnitId,
  );

  /// Whether the stored stock and prices count another unit than the chosen one.
  bool get _mustRecount =>
      _stored != null &&
      !_stored.hasVariant &&
      _baseUnitId != null &&
      _baseUnitId != _stored.baseUnitId;

  /// The stored product while its stock and expiry date are changed on its
  /// batches, or null when they are typed in here. Another base unit closes the
  /// batches, so then both are typed in again.
  Product? get _stockOnBatches =>
      _controller.usesBatches && _stored?.hasVariant == false && !_mustRecount
      ? _stored
      : null;

  /// Asks when the unit changed but the numbers did not, because 8 boxes are
  /// not 8 tablets.
  Future<bool> _confirmNumbers() async {
    final stored = _stored;
    if (_hasVariant || !_mustRecount || stored == null) return true;
    final isUnchanged =
        _stock.text.trim() == '${stored.stockQuantity}' &&
        _buyPrice.text.trim() == formatForInput(stored.buyPrice) &&
        _sellPrice.text.trim() == formatForInput(stored.sellPrice);
    if (!isUnchanged) return true;

    final unit = _baseUnit?.name ?? '';
    final confirmed = await confirmAction(
      context,
      title: 'recount_title'.trParams({'unit': unit}),
      message: 'recount_message'.trParams({
        'stock': '${formatNumber(stored.stockQuantity)} $unit',
        'buy': formatMoney(stored.buyPrice),
        'sell': formatMoney(stored.sellPrice),
      }),
      confirmLabel: 'save'.tr,
    );
    return confirmed == true;
  }

  Future<void> _save() async {
    final invalid = _formKey.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      Scrollable.ensureVisible(
        invalid.first.context,
        alignment: 0.2,
        duration: const Duration(milliseconds: 200),
      );
      return;
    }
    if (_hasVariant && _variants.isEmpty) {
      Get.snackbar('error'.tr, 'missing_variants_error'.tr);
      return;
    }

    if (!await _confirmNumbers() || !mounted) return;

    setState(() => _isSaving = true);
    try {
      await _store(_buildProduct());
      if (!mounted) return;
      Navigator.pop(context);
      Get.snackbar('success'.tr, 'saved_successfully'.tr);
    } on VariantInUseException catch (error) {
      // Put the removed variants back so the form matches what is stored.
      if (!mounted) return;
      setState(() {
        _hasVariant = true;
        for (final variant in error.variants) {
          if (!_variants.any((v) => v.id == variant.id)) _variants.add(variant);
        }
      });
      Get.snackbar(
        'error'.tr,
        'variant_in_use_error'.trParams({'name': error.names}),
      );
    } catch (error, stack) {
      debugPrint('Saving the product failed: $error\n$stack');
      Get.snackbar('error'.tr, 'save_failed'.tr);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  /// A product has no `copyWith`, so every stored field must be passed on here.
  /// A field that is left out is cleared in the database.
  Product _buildProduct() {
    String? text(TextEditingController field) {
      final value = field.text.trim();
      return value.isEmpty ? null : value;
    }

    final now = DateTime.now().toIso8601String();
    // The fields may still have what was typed in for another base unit.
    final onBatches = _stockOnBatches;
    return Product(
      id: _stored?.id,
      sellerId: _stored?.sellerId ?? 1,
      categoryId: _categoryId,
      brandId: _brandId,
      supplierId: _supplierId,
      name: _name.text.trim(),
      // Stays as it was imported unless it was edited.
      description: _description.text.trim() == plainText(_stored?.description)
          ? _stored?.description
          : text(_description),
      stockThreshold: int.parse(_lowStockLimit.text.trim()),
      sku: text(_sku),
      // Variants have their own stock and prices.
      stockQuantity: _hasVariant
          ? 0
          : onBatches?.stockQuantity ?? int.parse(_stock.text.trim()),
      sellPrice: _hasVariant ? 0 : double.parse(_sellPrice.text.trim()),
      buyPrice: _hasVariant ? 0 : double.parse(_buyPrice.text.trim()),
      expiredDate: onBatches == null ? text(_expiry) : onBatches.expiredDate,
      baseUnitId: _baseUnitId,
      hasVariant: _hasVariant,
      isActive: _stored?.isActive ?? true,
      createdAt: _stored == null ? now : _stored.createdAt,
      updatedAt: now,
    );
  }

  Future<void> _store(Product product) async {
    final variants = _hasVariant ? _variants : const <Variant>[];
    final int id;
    if (product.id case final storedId?) {
      id = storedId;
      // Variants first: this throws before anything is saved when a removed
      // variant still has sales or purchase history.
      await _variantRepository.syncForProduct(id, variants);
      await _controller.updateProduct(product);
    } else {
      id = await _controller.insertProduct(product);
      await _variantRepository.syncForProduct(id, variants);
    }
    await _controller.saveAttributeSelections(
      id,
      _hasVariant ? const [] : _buildSelections(id),
    );
    await _unitRepository.replaceForProduct(id, _units);
    await _controller.loadProducts();
  }

  List<ProductAttributeSelection> _buildSelections(int productId) {
    final pairs = {
      for (final draft in _attributes)
        if (draft.isComplete) (draft.attribute!.id!, draft.value!.id!),
    };
    return [
      for (final (attributeId, valueId) in pairs)
        ProductAttributeSelection(
          productId: productId,
          attributeId: attributeId,
          attributeValueId: valueId,
        ),
    ];
  }

  /// Opens a list page and returns what was tapped there.
  Future<T?> _pick<T>(String route) async {
    final result = await Get.toNamed(route, arguments: {'isPicker': true});
    return result is T ? result : null;
  }

  Future<void> _editVariant([Variant? variant]) async {
    final result = await VariantForm.show(context, variant);
    if (result == null || !mounted) return;
    setState(() {
      if (variant == null) {
        _variants.add(result);
      } else {
        _variants[_variants.indexOf(variant)] = result;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: _stored == null ? 'add_product'.tr : 'edit_product_btn'.tr,
      actions: [
        AppGuideButton(title: 'guide_title'.tr, route: AppRoutes.productGuide),
      ],
      bottomBar: AppBottomActionBar(
        actionLabel: 'save'.tr,
        onPressed: _isLoading || _isSaving ? null : _save,
      ),
      body: AppLoading(
        skeleton: const SkeletonForm(),
        child: _isLoading ? null : _buildForm(),
      ),
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      // Not a ListView: that drops fields out of view, and they would
      // not be checked when saving.
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.md,
          children: [
            _buildBasics(),
            if (_hasVariant)
              _buildVariants()
            else ...[
              _buildUnits(),
              _buildInventory(),
              AppSection(
                title: 'attributes'.tr,
                child: AttributeFields(drafts: _attributes),
              ),
            ],
            _buildMore(),
          ],
        ),
      ),
    );
  }

  Widget _buildBasics() {
    final brand = Get.find<BrandController>().brands.firstWhereOrNull(
      (brand) => brand.id == _brandId,
    );
    final category = Get.find<CategoryController>().categories.firstWhereOrNull(
      (category) => category.id == _categoryId,
    );

    return AppSection(
      title: 'basic_information'.tr,
      child: Column(
        spacing: AppSpace.lg,
        children: [
          CustomTextField(
            controller: _name,
            label: 'product_name'.tr,
            isRequired: true,
            validator: requiredText,
          ),
          CustomNavSelector(
            // A new choice starts without the old error.
            key: ValueKey('brand $_brandId'),
            label: 'brand_singular'.tr,
            value: _brandId == null
                ? ''
                : brand?.name ?? _stored?.brandName ?? '',
            isRequired: true,
            validator: (_) => _brandId == null ? 'required_field'.tr : null,
            onTap: () async {
              final brand = await _pick<Brand>(AppRoutes.brands);
              if (brand != null) setState(() => _brandId = brand.id);
            },
          ),
          CustomNavSelector(
            // A new choice starts without the old error.
            key: ValueKey('category $_categoryId'),
            label: 'category_singular'.tr,
            value: _categoryId == null
                ? ''
                : category?.name ?? _stored?.categoryName ?? '',
            isRequired: true,
            validator: (_) => _categoryId == null ? 'required_field'.tr : null,
            onTap: () async {
              final category = await _pick<Category>(AppRoutes.categories);
              if (category != null) setState(() => _categoryId = category.id);
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('has_variants'.tr, style: AppText.body),
            value: _hasVariant,
            onChanged: (value) => setState(() => _hasVariant = value),
          ),
        ],
      ),
    );
  }

  Widget _buildUnits() {
    return ProductUnitsSection(
      baseUnit: _baseUnit,
      units: _units,
      block: _baseUnitBlock,
      mustRecount: _mustRecount,
      onBaseUnitChanged: (unit) => setState(() => _baseUnitId = unit?.id),
      onUnitsChanged: (units) => setState(() => _units = units),
    );
  }

  /// The label of a field that counts base units, `Stock (Tablet)`.
  String _labelInUnit(String key) {
    final unit = _hasVariant ? null : _baseUnit;
    return unit == null ? key.tr : '${key.tr} (${unit.name})';
  }

  Widget _buildInventory() {
    final onBatches = _stockOnBatches;

    return AppSection(
      title: 'inventory_pricing'.tr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.lg,
        children: [
          CustomTextField(
            controller: _sku,
            label: 'sku_barcode'.tr,
            isRequired: true,
            validator: requiredText,
            suffixIcon: BarcodeScannerButton(
              onScan: (code) => _sku.text = code,
            ),
          ),
          if (onBatches != null) ...[
            StockOnBatches(
              label: _labelInUnit('stock'),
              stock: onBatches.stockQuantity,
            ),
            _buildLowStockLimit(),
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.md,
              children: [
                Expanded(
                  child: CustomTextField(
                    controller: _stock,
                    label: _labelInUnit('stock'),
                    isRequired: true,
                    keyboardType: TextInputType.number,
                    validator: requiredCount,
                  ),
                ),
                Expanded(child: _buildLowStockLimit()),
              ],
            ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.md,
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: _buyPrice,
                      label: _labelInUnit('buy_price'),
                      isRequired: true,
                      keyboardType: _number,
                      validator: requiredPrice,
                    ),
                  ),
                  Expanded(
                    child: CustomTextField(
                      controller: _sellPrice,
                      label: _labelInUnit('sell_price'),
                      isRequired: true,
                      keyboardType: _number,
                      validator: requiredPrice,
                    ),
                  ),
                ],
              ),
              _buildProfit(),
            ],
          ),
          if (onBatches == null)
            CustomDateField(controller: _expiry, label: 'expired_date'.tr),
        ],
      ),
    );
  }

  /// Follows the two prices while typing.
  Widget _buildProfit() {
    return ListenableBuilder(
      listenable: Listenable.merge([_buyPrice, _sellPrice]),
      builder: (context, _) {
        final buy = double.tryParse(_buyPrice.text.trim());
        final sell = double.tryParse(_sellPrice.text.trim());
        if (buy == null || sell == null) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.only(top: AppSpace.sm),
          child: Text(
            'profit_amount'.trParams({'amount': formatMoney(sell - buy)}),
            style: AppText.detail.copyWith(
              color: sell < buy ? AppColors.danger : null,
            ),
          ),
        );
      },
    );
  }

  Widget _buildLowStockLimit() {
    return CustomTextField(
      controller: _lowStockLimit,
      label: 'low_stock_limit'.tr,
      isRequired: true,
      keyboardType: TextInputType.number,
      validator: requiredCount,
    );
  }

  Widget _buildVariants() {
    return AppSection(
      title: 'variants'.tr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          VariantList(
            rows: [
              for (final variant in _variants)
                VariantRow(
                  variant: variant,
                  onTap: () => _editVariant(variant),
                  menu: [
                    AppMenuItem.edit(() => _editVariant(variant)),
                    AppMenuItem.delete(
                      () => setState(() => _variants.remove(variant)),
                    ),
                  ],
                ),
            ],
          ),
          AddButton(label: 'add_variant'.tr, onPressed: _editVariant),
          const SizedBox(height: AppSpace.lg),
          _buildLowStockLimit(),
        ],
      ),
    );
  }

  Widget _buildMore() {
    return AppSection(
      title: 'more_details'.tr,
      isCollapsible: true,
      child: Column(
        spacing: AppSpace.lg,
        children: [
          SupplierField(
            supplierId: _supplierId,
            onChanged: (id) => setState(() => _supplierId = id),
          ),
          CustomTextField(
            controller: _description,
            label: 'description'.tr,
            maxLines: 3,
          ),
        ],
      ),
    );
  }
}
