typedef SampleUnit = ({String name, int size, double price});
typedef SampleVariant = ({
  String name,
  int stock,
  double buyPrice,
  double sellPrice,
});

/// [quantity] and the prices count the unit [option] of the product, the first
/// one being the base unit.
typedef SampleBatch = ({
  int option,
  int quantity,
  double buyPrice,
  double sellPrice,
});

/// A product of a sample shop. Names are translation keys, or words that are
/// the same in every language.
class SampleProduct {
  const SampleProduct(
    this.name, {
    required this.category,
    this.brand,
    this.stock = 0,
    this.buyPrice = 0,
    this.sellPrice = 0,
    this.baseUnit,
    this.units = const [],
    this.variants = const [],
    this.attributes = const {},
    this.expiresInDays,
  });

  final String name;
  final String category;
  final String? brand;

  /// Before the first sample sale. Like the prices, it counts [baseUnit], and
  /// products with [variants] have it there instead.
  final int stock;
  final double buyPrice;
  final double sellPrice;
  final String? baseUnit;

  /// The units bigger than [baseUnit], smallest first.
  final List<SampleUnit> units;
  final List<SampleVariant> variants;
  final Map<String, String> attributes;
  final int? expiresInDays;
}

/// The products of one kind of business. What happens in the shop is the same
/// for all of them, see `SampleDataService`: it sells the last product until
/// nothing is left and the one before it until the stock is low, so these two
/// have a small stock and neither units nor variants.
class SampleShop {
  const SampleShop(this.name, this.products, {this.newBatch});

  final String name;
  final List<SampleProduct> products;

  /// What the first purchase brings of the first product, at other prices than
  /// the stock before it. A shop with it uses batches.
  final SampleBatch? newBatch;

  static const all = [
    SampleShop(
      'guide_pharmacy',
      [
        SampleProduct(
          'Biogesic 500 mg',
          category: 'catalog_guide_painkillers',
          brand: 'Unilab',
          // A few strips are left of it, so that a sale can use two batches.
          stock: 160,
          buyPrice: 100,
          sellPrice: 150,
          baseUnit: 'Tablet',
          units: [
            (name: 'Strip', size: 10, price: 1300),
            (name: 'Box', size: 100, price: 12000),
          ],
          attributes: {'guide_strength': '500 mg'},
          expiresInDays: 400,
        ),
        SampleProduct(
          'Decolgen',
          category: 'catalog_guide_cold',
          brand: 'Unilab',
          stock: 200,
          buyPrice: 120,
          sellPrice: 200,
          baseUnit: 'Tablet',
          units: [(name: 'Strip', size: 10, price: 1800)],
          expiresInDays: 300,
        ),
        SampleProduct(
          'Panadol 500 mg',
          category: 'catalog_guide_painkillers',
          brand: 'Haleon',
          stock: 150,
          buyPrice: 180,
          sellPrice: 300,
          baseUnit: 'Tablet',
          units: [(name: 'Strip', size: 10, price: 2700)],
          attributes: {'guide_strength': '500 mg'},
          expiresInDays: 500,
        ),
        SampleProduct(
          'guide_syrup',
          category: 'catalog_guide_cold',
          stock: 24,
          buyPrice: 2500,
          sellPrice: 3500,
          attributes: {'guide_size': '60 ml'},
          expiresInDays: 20,
        ),
        SampleProduct(
          'sample_vitamin_c',
          category: 'sample_vitamins',
          stock: 5,
          buyPrice: 8000,
          sellPrice: 12000,
          expiresInDays: 250,
        ),
        SampleProduct(
          'sample_bandage',
          category: 'sample_first_aid',
          stock: 4,
          buyPrice: 1000,
          sellPrice: 1500,
        ),
      ],
      newBatch: (option: 1, quantity: 20, buyPrice: 1200, sellPrice: 1500),
    ),
    SampleShop('guide_grocery', [
      SampleProduct(
        'guide_cola',
        category: 'sample_drinks',
        stock: 240,
        buyPrice: 900,
        sellPrice: 1200,
        baseUnit: 'Can',
        units: [(name: 'Case', size: 24, price: 27000)],
        expiresInDays: 200,
      ),
      SampleProduct(
        'guide_noodles',
        category: 'catalog_guide_snacks',
        stock: 150,
        buyPrice: 450,
        sellPrice: 600,
        baseUnit: 'Pack',
        units: [(name: 'Case', size: 30, price: 16500)],
        attributes: {'attribute_guide_flavour': 'attribute_guide_chicken'},
        expiresInDays: 150,
      ),
      SampleProduct(
        'Nescafé 3in1',
        category: 'catalog_guide_coffee',
        brand: 'Nestlé',
        stock: 60,
        buyPrice: 5500,
        sellPrice: 6800,
        expiresInDays: 300,
      ),
      SampleProduct(
        'KitKat',
        category: 'catalog_guide_snacks',
        brand: 'Nestlé',
        stock: 40,
        buyPrice: 800,
        sellPrice: 1100,
        expiresInDays: 20,
      ),
      SampleProduct(
        'Premier Coffee Mix',
        category: 'catalog_guide_coffee',
        brand: 'Premier',
        stock: 5,
        buyPrice: 5000,
        sellPrice: 6200,
        expiresInDays: 250,
      ),
      SampleProduct(
        'guide_soap',
        category: 'sample_household',
        stock: 4,
        buyPrice: 700,
        sellPrice: 1000,
      ),
    ]),
    SampleShop('guide_clothes', [
      SampleProduct(
        'guide_tshirt',
        category: 'catalog_guide_tshirts',
        variants: [
          (name: 'M', stock: 12, buyPrice: 5000, sellPrice: 8000),
          (name: 'L', stock: 10, buyPrice: 5000, sellPrice: 8000),
          (name: 'XL', stock: 6, buyPrice: 5500, sellPrice: 9000),
        ],
      ),
      SampleProduct(
        'Adidas T-shirt',
        category: 'catalog_guide_tshirts',
        brand: 'Adidas',
        variants: [
          (name: 'M', stock: 10, buyPrice: 18000, sellPrice: 25000),
          (name: 'L', stock: 8, buyPrice: 18000, sellPrice: 25000),
        ],
      ),
      SampleProduct(
        'Adidas Samba',
        category: 'catalog_guide_shoes',
        brand: 'Adidas',
        variants: [
          (name: '40', stock: 6, buyPrice: 95000, sellPrice: 125000),
          (name: '41', stock: 6, buyPrice: 95000, sellPrice: 125000),
          (name: '42', stock: 4, buyPrice: 95000, sellPrice: 125000),
        ],
      ),
      SampleProduct(
        'guide_handkerchief',
        category: 'sample_accessories',
        stock: 40,
        buyPrice: 500,
        sellPrice: 1000,
        attributes: {'attribute_guide_material': 'attribute_guide_cotton'},
      ),
      SampleProduct(
        'guide_socks',
        category: 'sample_accessories',
        stock: 5,
        buyPrice: 800,
        sellPrice: 1500,
        attributes: {'attribute_guide_material': 'attribute_guide_cotton'},
      ),
      SampleProduct(
        'sample_belt',
        category: 'sample_accessories',
        stock: 4,
        buyPrice: 4000,
        sellPrice: 7000,
      ),
    ]),
    SampleShop('guide_phones', [
      SampleProduct(
        'Redmi Note 13',
        category: 'catalog_guide_phones',
        brand: 'Xiaomi',
        variants: [
          (name: '128 GB', stock: 9, buyPrice: 450000, sellPrice: 500000),
          (name: '256 GB', stock: 9, buyPrice: 540000, sellPrice: 600000),
        ],
      ),
      SampleProduct(
        'Galaxy A15',
        category: 'catalog_guide_phones',
        brand: 'Samsung',
        stock: 12,
        buyPrice: 380000,
        sellPrice: 430000,
        attributes: {
          'attribute_guide_screen': '6.5"',
          'attribute_guide_warranty': 'attribute_guide_1_year',
        },
      ),
      SampleProduct(
        'Samsung Charger 25W',
        category: 'catalog_guide_chargers',
        brand: 'Samsung',
        stock: 20,
        buyPrice: 25000,
        sellPrice: 35000,
        attributes: {'attribute_guide_warranty': 'attribute_guide_6_months'},
      ),
      SampleProduct(
        'guide_screen_protector',
        category: 'sample_accessories',
        stock: 60,
        buyPrice: 1000,
        sellPrice: 3000,
      ),
      SampleProduct(
        'sample_phone_case',
        category: 'sample_accessories',
        stock: 5,
        buyPrice: 2500,
        sellPrice: 5000,
      ),
      SampleProduct(
        'sample_earphones',
        category: 'sample_accessories',
        stock: 4,
        buyPrice: 6000,
        sellPrice: 10000,
      ),
    ]),
    SampleShop('guide_cosmetics', [
      SampleProduct(
        'guide_cream',
        category: 'catalog_guide_skin',
        stock: 40,
        buyPrice: 4000,
        sellPrice: 5500,
        attributes: {
          'guide_size': '50 ml',
          'attribute_guide_skin': 'attribute_guide_dry',
        },
        expiresInDays: 350,
      ),
      SampleProduct(
        'Nivea Soft',
        category: 'catalog_guide_skin',
        brand: 'Nivea',
        stock: 30,
        buyPrice: 6500,
        sellPrice: 8500,
        attributes: {'guide_size': '100 ml'},
        expiresInDays: 500,
      ),
      SampleProduct(
        'guide_shampoo',
        category: 'sample_hair',
        stock: 240,
        buyPrice: 150,
        sellPrice: 250,
        baseUnit: 'Sachet',
        units: [(name: 'Strip', size: 12, price: 2700)],
        expiresInDays: 300,
      ),
      SampleProduct(
        'Nivea Roll-on',
        category: 'catalog_guide_deodorant',
        brand: 'Nivea',
        stock: 25,
        buyPrice: 4500,
        sellPrice: 6000,
        expiresInDays: 20,
      ),
      SampleProduct(
        'Vaseline Lotion',
        category: 'catalog_guide_skin',
        brand: 'Vaseline',
        stock: 5,
        buyPrice: 5500,
        sellPrice: 7500,
        expiresInDays: 400,
      ),
      SampleProduct(
        'sample_lipstick',
        category: 'sample_makeup',
        stock: 4,
        buyPrice: 5000,
        sellPrice: 8000,
      ),
    ]),
    SampleShop('guide_hardware', [
      SampleProduct(
        'guide_wire',
        category: 'sample_electrical',
        stock: 900,
        buyPrice: 600,
        sellPrice: 800,
        baseUnit: 'Metre',
        units: [(name: 'Roll', size: 100, price: 70000)],
        attributes: {'attribute_guide_thickness': '2.5 mm'},
      ),
      SampleProduct(
        'guide_screws',
        category: 'sample_fasteners',
        stock: 2000,
        buyPrice: 30,
        sellPrice: 50,
        baseUnit: 'Piece',
        units: [(name: 'Box', size: 200, price: 9000)],
      ),
      SampleProduct(
        'Bosch Drill Bit 6 mm',
        category: 'catalog_guide_bits',
        brand: 'Bosch',
        stock: 40,
        buyPrice: 2500,
        sellPrice: 4000,
      ),
      SampleProduct(
        'Bosch Drill',
        category: 'catalog_guide_tools',
        brand: 'Bosch',
        stock: 12,
        buyPrice: 145000,
        sellPrice: 175000,
      ),
      SampleProduct(
        'Makita Drill',
        category: 'catalog_guide_tools',
        brand: 'Makita',
        stock: 5,
        buyPrice: 180000,
        sellPrice: 215000,
      ),
      SampleProduct(
        'guide_battery',
        category: 'sample_electrical',
        stock: 4,
        buyPrice: 400,
        sellPrice: 600,
      ),
    ]),
  ];
}
