/// Every table, in an order in which each one only refers to those before it.
const List<String> createTables = [
  createSellerTable,
  createRegionTable,
  createTownshipTable,
  createCategoryTable,
  createBrandTable,
  createSupplierTable,
  createPaymentTable,
  createPaymentAccountTable,
  createUnitTable,
  createProductTable,
  createProductUnitTable,
  createVariantTable,
  createOrderTable,
  createOrderProductTable,
  createOrderReturnTable,
  createOrderReturnProductsTable,
  createPurchaseTable,
  createPurchaseProductTable,
  createPurchasePaymentTable,
  createProductBatchTable,
  createProductBatchUnitTable,
  createStockMovementTable,
  createExpenseCategoryTable,
  createExpenseTable,
  createCashRegisterTable,
  createRegisterMovementTable,
  createPrinterTable,
  createSettingsTable,
  createExportTable,
  createImportTable,
  createAttributeTable,
  createAttributeValueTable,
  createProductAttributeValueTable,
];

const String createSellerTable = '''
CREATE TABLE sellers (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  phone TEXT,
  email TEXT,
  address TEXT,
  created_at TEXT,
  updated_at TEXT
);
''';

const String createRegionTable = '''
CREATE TABLE regions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  created_at TEXT,
  updated_at TEXT
);
''';

const String createTownshipTable = '''
CREATE TABLE townships (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  region_id INTEGER NOT NULL,
  name TEXT NOT NULL,
  created_at TEXT,
  updated_at TEXT,
  FOREIGN KEY (region_id) REFERENCES regions(id)
);
''';

const String createCategoryTable = '''
CREATE TABLE categories (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  seller_id INTEGER NOT NULL,
  parent_id INTEGER,
  name TEXT NOT NULL,
  description TEXT,
  is_sub_category INTEGER NOT NULL DEFAULT 0,
  created_at TEXT,
  updated_at TEXT,
  FOREIGN KEY (seller_id) REFERENCES sellers(id),
  FOREIGN KEY (parent_id) REFERENCES categories(id)
);
''';

const String createBrandTable = '''
CREATE TABLE brands (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  seller_id INTEGER NOT NULL,
  name TEXT NOT NULL,
  description TEXT,
  created_at TEXT,
  updated_at TEXT,
  FOREIGN KEY (seller_id) REFERENCES sellers(id)
);
''';

const String createSupplierTable = '''
CREATE TABLE suppliers (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  phone TEXT,
  email TEXT,
  address TEXT,
  created_at TEXT,
  updated_at TEXT
);
''';

const String createPaymentTable = '''
CREATE TABLE payments (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  note TEXT,
  is_published INTEGER NOT NULL DEFAULT 0,
  is_cash INTEGER NOT NULL DEFAULT 0,
  created_at TEXT,
  updated_at TEXT
);
''';

const String createPaymentAccountTable = '''
CREATE TABLE payment_accounts (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  payment_id INTEGER NOT NULL,
  number TEXT NOT NULL,
  name TEXT NOT NULL,
  created_at TEXT,
  updated_at TEXT,
  FOREIGN KEY (payment_id) REFERENCES payments(id)
);
''';

const String createUnitTable = '''
CREATE TABLE units (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL UNIQUE COLLATE NOCASE,
  created_at TEXT,
  updated_at TEXT
);
''';

const String createProductTable = '''
CREATE TABLE products (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  seller_id INTEGER NOT NULL,
  category_id INTEGER,
  brand_id INTEGER,
  supplier_id INTEGER,
  sku TEXT,
  name TEXT NOT NULL,
  description TEXT,
  stock_quantity INTEGER NOT NULL DEFAULT 0,
  stock_threshold INTEGER NOT NULL DEFAULT 0,
  sell_price REAL NOT NULL DEFAULT 0,
  buy_price REAL NOT NULL DEFAULT 0,
  has_variant INTEGER NOT NULL DEFAULT 0,
  is_active INTEGER NOT NULL DEFAULT 1,
  expired_date TEXT,
  base_unit_id INTEGER,
  created_at TEXT,
  updated_at TEXT,
  FOREIGN KEY (seller_id) REFERENCES sellers(id),
  FOREIGN KEY (category_id) REFERENCES categories(id),
  FOREIGN KEY (brand_id) REFERENCES brands(id),
  FOREIGN KEY (supplier_id) REFERENCES suppliers(id),
  FOREIGN KEY (base_unit_id) REFERENCES units(id)
);
''';

/// The units of a product that are bigger than its base unit. The stock and the
/// prices of the base unit itself are in `products`.
const String createProductUnitTable = '''
CREATE TABLE IF NOT EXISTS product_units (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  product_id INTEGER NOT NULL,
  unit_id INTEGER NOT NULL,
  conversion_rate REAL NOT NULL,
  selling_price REAL NOT NULL DEFAULT 0,
  barcode TEXT,
  created_at TEXT,
  updated_at TEXT,
  UNIQUE (product_id, unit_id),
  FOREIGN KEY (product_id) REFERENCES products(id),
  FOREIGN KEY (unit_id) REFERENCES units(id)
);
''';

const String createVariantTable = '''
CREATE TABLE variants (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  product_id INTEGER NOT NULL,
  name TEXT,
  attributes TEXT,
  sku TEXT,
  stock_quantity INTEGER NOT NULL DEFAULT 0,
  sell_price REAL NOT NULL DEFAULT 0,
  buy_price REAL NOT NULL DEFAULT 0,
  expired_date TEXT,
  created_at TEXT,
  updated_at TEXT,
  FOREIGN KEY (product_id) REFERENCES products(id)
);
''';

const String createOrderTable = '''
CREATE TABLE orders (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  invoice_number TEXT NOT NULL UNIQUE,
  seller_id INTEGER NOT NULL,
  customer_name TEXT,
  customer_phone TEXT,
  status TEXT NOT NULL DEFAULT 'new',
  sub_total REAL NOT NULL DEFAULT 0,
  delivery_fees REAL NOT NULL DEFAULT 0,
  total_price REAL NOT NULL DEFAULT 0,
  payment_id INTEGER,
  payment_account_id INTEGER,
  tax REAL NOT NULL DEFAULT 0,
  tax_price REAL NOT NULL DEFAULT 0,
  given_amount REAL NOT NULL DEFAULT 0,
  change_amount REAL NOT NULL DEFAULT 0,
  note TEXT,
  image_path TEXT,
  created_at TEXT,
  updated_at TEXT,
  FOREIGN KEY (seller_id) REFERENCES sellers(id),
  FOREIGN KEY (payment_id) REFERENCES payments(id),
  FOREIGN KEY (payment_account_id) REFERENCES payment_accounts(id)
);
''';

const String createOrderProductTable = '''
CREATE TABLE order_products (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  order_id INTEGER NOT NULL,
  product_id INTEGER NOT NULL,
  variant_id INTEGER,
  attributes TEXT,
  price REAL NOT NULL DEFAULT 0,
  discount_price REAL NOT NULL DEFAULT 0,
  discount REAL NOT NULL DEFAULT 0,
  quantity INTEGER NOT NULL DEFAULT 1,
  profit REAL NOT NULL DEFAULT 0,
  original_buy_price REAL NOT NULL DEFAULT 0,
  original_price REAL NOT NULL DEFAULT 0,
  total_refunded_amount REAL NOT NULL DEFAULT 0,
  unit_name TEXT,
  conversion_rate REAL NOT NULL DEFAULT 1,
  created_at TEXT,
  updated_at TEXT,
  FOREIGN KEY (order_id) REFERENCES orders(id),
  FOREIGN KEY (product_id) REFERENCES products(id),
  FOREIGN KEY (variant_id) REFERENCES variants(id)
);
''';

/// For loading orders and their products page by page, newest first. The first
/// one must match `orderTime` in `order_filter.dart`.
const List<String> createOrderIndexes = [
  "CREATE INDEX IF NOT EXISTS idx_orders_time ON orders(replace(created_at, 'T', ' '), id)",
  'CREATE INDEX IF NOT EXISTS idx_order_products_order ON order_products(order_id)',
];

const String createOrderReturnTable = '''
CREATE TABLE order_returns (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  invoice_number TEXT NOT NULL UNIQUE,
  order_id INTEGER NOT NULL,
  seller_id INTEGER NOT NULL,
  total_refund_amount REAL NOT NULL DEFAULT 0,
  restocking_decision TEXT,
  payment_slip TEXT,
  payment_id INTEGER,
  created_at TEXT,
  updated_at TEXT,
  FOREIGN KEY (order_id) REFERENCES orders(id),
  FOREIGN KEY (seller_id) REFERENCES sellers(id),
  FOREIGN KEY (payment_id) REFERENCES payments(id)
);
''';

const String createOrderReturnProductsTable = '''
CREATE TABLE order_return_products (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  order_return_id INTEGER NOT NULL,
  order_product_id INTEGER NOT NULL,
  quantity INTEGER NOT NULL DEFAULT 0,
  individual_reason TEXT,
  condition_notes TEXT,
  unit_refund_amount REAL NOT NULL DEFAULT 0,
  total_refund_amount REAL NOT NULL DEFAULT 0,
  is_restocked INTEGER NOT NULL DEFAULT 0,
  created_at TEXT,
  updated_at TEXT,
  FOREIGN KEY (order_return_id) REFERENCES order_returns(id),
  FOREIGN KEY (order_product_id) REFERENCES order_products(id)
);
''';

const String createPurchaseTable = '''
CREATE TABLE purchases (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  invoice_number TEXT NOT NULL UNIQUE,
  seller_id INTEGER NOT NULL,
  supplier_id INTEGER,
  total_amount REAL NOT NULL DEFAULT 0,
  paid_amount REAL NOT NULL DEFAULT 0,
  due_amount REAL NOT NULL DEFAULT 0,
  status TEXT NOT NULL DEFAULT 'pending',
  note TEXT,
  payment_id INTEGER,
  created_at TEXT,
  updated_at TEXT,
  FOREIGN KEY (seller_id) REFERENCES sellers(id),
  FOREIGN KEY (supplier_id) REFERENCES suppliers(id),
  FOREIGN KEY (payment_id) REFERENCES payments(id)
);
''';

const String createPurchaseProductTable = '''
CREATE TABLE purchase_products (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  purchase_id INTEGER NOT NULL,
  product_id INTEGER NOT NULL,
  variant_id INTEGER,
  quantity INTEGER NOT NULL DEFAULT 0,
  cost_price REAL NOT NULL DEFAULT 0,
  sell_price REAL NOT NULL DEFAULT 0,
  total_cost REAL NOT NULL DEFAULT 0,
  purchase_unit_id INTEGER,
  purchase_qty INTEGER,
  batch_number TEXT,
  expired_date TEXT,
  created_at TEXT,
  updated_at TEXT,
  FOREIGN KEY (purchase_id) REFERENCES purchases(id),
  FOREIGN KEY (product_id) REFERENCES products(id),
  FOREIGN KEY (variant_id) REFERENCES variants(id),
  FOREIGN KEY (purchase_unit_id) REFERENCES units(id)
);
''';

/// Payments made after a purchase was saved. `purchases.paid_amount` is the sum
/// of these and of what was paid when it was saved.
const String createPurchasePaymentTable = '''
CREATE TABLE IF NOT EXISTS purchase_payments (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  purchase_id INTEGER NOT NULL,
  amount REAL NOT NULL DEFAULT 0,
  payment_id INTEGER,
  created_at TEXT,
  FOREIGN KEY (purchase_id) REFERENCES purchases(id),
  FOREIGN KEY (payment_id) REFERENCES payments(id)
);
''';

const String createExpenseCategoryTable = '''
CREATE TABLE expanse_categories (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  icon TEXT,
  created_at TEXT,
  updated_at TEXT
);
''';

const String createExpenseTable = '''
CREATE TABLE expanses (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  expanse_category_id INTEGER NOT NULL,
  amount REAL NOT NULL DEFAULT 0,
  description TEXT,
  payment_method TEXT NOT NULL,
  transaction_type TEXT NOT NULL DEFAULT 'drawing',
  created_at TEXT,
  updated_at TEXT,
  FOREIGN KEY (expanse_category_id) REFERENCES expanse_categories(id)
);
''';

const String createPrinterTable = '''
CREATE TABLE printers (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  type TEXT,
  address TEXT,
  is_default INTEGER NOT NULL DEFAULT 0,
  created_at TEXT,
  updated_at TEXT
);
''';

const String createSettingsTable = '''
CREATE TABLE settings (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  seller_id INTEGER,
  store_name TEXT,
  receipt_phone TEXT,
  receipt_address TEXT,
  currency_code TEXT NOT NULL DEFAULT 'MMK',
  currency_symbol TEXT NOT NULL DEFAULT 'Ks',
  receipt_header TEXT,
  receipt_footer TEXT,
  default_payment_id INTEGER,
  tax_rate REAL NOT NULL DEFAULT 0,
  paper_size INTEGER NOT NULL DEFAULT 80,
  batch_stock_enabled INTEGER NOT NULL DEFAULT 0,
  cash_register_enabled INTEGER NOT NULL DEFAULT 0,
  created_at TEXT,
  updated_at TEXT,
  FOREIGN KEY (seller_id) REFERENCES sellers(id),
  FOREIGN KEY (default_payment_id) REFERENCES payments(id)
);
''';

const String createExportTable = '''
CREATE TABLE IF NOT EXISTS exports (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  completed_at TEXT,
  file_disk TEXT NOT NULL,
  file_name TEXT,
  exporter TEXT NOT NULL,
  processed_rows INTEGER NOT NULL DEFAULT 0,
  total_rows INTEGER NOT NULL,
  successful_rows INTEGER NOT NULL DEFAULT 0,
  created_at TEXT,
  updated_at TEXT
);
''';

const String createImportTable = '''
CREATE TABLE IF NOT EXISTS imports (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  import_type TEXT NOT NULL,
  target_table TEXT,
  file_name TEXT NOT NULL,
  file_path TEXT NOT NULL,
  importer TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'completed',
  processed_rows INTEGER NOT NULL DEFAULT 0,
  total_rows INTEGER NOT NULL DEFAULT 0,
  successful_rows INTEGER NOT NULL DEFAULT 0,
  failed_rows INTEGER NOT NULL DEFAULT 0,
  error_message TEXT,
  seller_id INTEGER,
  completed_at TEXT,
  created_at TEXT,
  updated_at TEXT,
  FOREIGN KEY (seller_id) REFERENCES sellers(id)
);
''';

const String createAttributeTable = '''
CREATE TABLE attributes (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  seller_id INTEGER NOT NULL,
  name TEXT NOT NULL,
  type TEXT NOT NULL,
  created_at TEXT,
  updated_at TEXT,
  FOREIGN KEY (seller_id) REFERENCES sellers(id)
);
''';

const String createAttributeValueTable = '''
CREATE TABLE attribute_values (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  attribute_id INTEGER NOT NULL,
  value TEXT NOT NULL,
  color_code TEXT,
  created_at TEXT,
  updated_at TEXT,
  FOREIGN KEY (attribute_id) REFERENCES attributes(id)
);
''';

const String createProductAttributeValueTable = '''
CREATE TABLE product_attribute_values (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  product_id INTEGER NOT NULL,
  attribute_id INTEGER NOT NULL,
  attribute_value_id INTEGER NOT NULL,
  created_at TEXT,
  updated_at TEXT,
  FOREIGN KEY (product_id) REFERENCES products(id),
  FOREIGN KEY (attribute_id) REFERENCES attributes(id),
  FOREIGN KEY (attribute_value_id) REFERENCES attribute_values(id)
);
''';

/// The pieces of one purchase that have their own expiry date and prices, all
/// counted in the base unit. Only used while `settings.batch_stock_enabled` is
/// on. `purchase_product_id` is null for the stock from before, and for a batch
/// that was added by hand.
const String createProductBatchTable = '''
CREATE TABLE IF NOT EXISTS product_batches (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  product_id INTEGER NOT NULL,
  variant_id INTEGER,
  purchase_product_id INTEGER,
  batch_number TEXT,
  expired_date TEXT,
  received_at TEXT NOT NULL,
  quantity_in INTEGER NOT NULL,
  quantity_left INTEGER NOT NULL,
  buy_price REAL NOT NULL DEFAULT 0,
  sell_price REAL NOT NULL DEFAULT 0,
  created_at TEXT,
  updated_at TEXT,
  FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE,
  FOREIGN KEY (variant_id) REFERENCES variants(id) ON DELETE CASCADE,
  FOREIGN KEY (purchase_product_id) REFERENCES purchase_products(id)
);
''';

/// The prices of a batch in the units bigger than the base unit.
const String createProductBatchUnitTable = '''
CREATE TABLE IF NOT EXISTS product_batch_units (
  batch_id INTEGER NOT NULL,
  unit_id INTEGER NOT NULL,
  selling_price REAL NOT NULL DEFAULT 0,
  PRIMARY KEY (batch_id, unit_id),
  FOREIGN KEY (batch_id) REFERENCES product_batches(id) ON DELETE CASCADE,
  FOREIGN KEY (unit_id) REFERENCES units(id) ON DELETE CASCADE
);
''';

/// Every change of a stock number, in base units. `batch_id` is null while batch
/// stock is off.
const String createStockMovementTable = '''
CREATE TABLE IF NOT EXISTS stock_movements (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  product_id INTEGER NOT NULL,
  variant_id INTEGER,
  batch_id INTEGER,
  type TEXT NOT NULL,
  quantity INTEGER NOT NULL,
  stock_after INTEGER NOT NULL,
  order_product_id INTEGER,
  order_return_id INTEGER,
  purchase_product_id INTEGER,
  created_at TEXT NOT NULL,
  FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE,
  FOREIGN KEY (variant_id) REFERENCES variants(id) ON DELETE CASCADE,
  FOREIGN KEY (batch_id) REFERENCES product_batches(id) ON DELETE SET NULL,
  FOREIGN KEY (order_product_id) REFERENCES order_products(id),
  FOREIGN KEY (order_return_id) REFERENCES order_returns(id) ON DELETE SET NULL,
  FOREIGN KEY (purchase_product_id) REFERENCES purchase_products(id)
);
''';

/// One opening of the cash register. It is open while `closed_at` is null.
const String createCashRegisterTable = '''
CREATE TABLE IF NOT EXISTS cash_registers (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  opened_at TEXT NOT NULL,
  opening_amount REAL NOT NULL,
  opened_by TEXT,
  closed_at TEXT,
  expected_amount REAL,
  counted_amount REAL,
  kept_amount REAL,
  closed_by TEXT,
  note TEXT
);
''';

/// Money that came in or went out while a register was open, with every payment
/// method. Only the cash of them counts for the drawer.
const String createRegisterMovementTable = '''
CREATE TABLE IF NOT EXISTS register_movements (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  register_id INTEGER NOT NULL,
  type TEXT NOT NULL,
  payment_id INTEGER,
  amount REAL NOT NULL,
  note TEXT,
  order_id INTEGER,
  order_return_id INTEGER,
  expanse_id INTEGER,
  purchase_id INTEGER,
  purchase_payment_id INTEGER,
  created_at TEXT NOT NULL,
  FOREIGN KEY (register_id) REFERENCES cash_registers(id),
  FOREIGN KEY (payment_id) REFERENCES payments(id),
  FOREIGN KEY (order_id) REFERENCES orders(id),
  FOREIGN KEY (order_return_id) REFERENCES order_returns(id) ON DELETE SET NULL,
  FOREIGN KEY (expanse_id) REFERENCES expanses(id) ON DELETE SET NULL,
  FOREIGN KEY (purchase_id) REFERENCES purchases(id),
  FOREIGN KEY (purchase_payment_id) REFERENCES purchase_payments(id) ON DELETE SET NULL
);
''';

/// The indexes of the stock and of the cash register. The unique ones allow only
/// one cash method and one open register.
const List<String> createIndexes = [
  '''
CREATE UNIQUE INDEX IF NOT EXISTS idx_payments_cash
  ON payments (is_cash) WHERE is_cash = 1;
''',
  '''
CREATE UNIQUE INDEX IF NOT EXISTS idx_cash_registers_open
  ON cash_registers ((closed_at IS NULL)) WHERE closed_at IS NULL;
''',
  '''
CREATE INDEX IF NOT EXISTS idx_register_movements_register
  ON register_movements (register_id, id);
''',
  '''
CREATE INDEX IF NOT EXISTS idx_product_batches_stock
  ON product_batches (product_id, variant_id) WHERE quantity_left > 0;
''',
  '''
CREATE INDEX IF NOT EXISTS idx_stock_movements_product
  ON stock_movements (product_id, id);
''',
  '''
CREATE INDEX IF NOT EXISTS idx_stock_movements_order_product
  ON stock_movements (order_product_id) WHERE order_product_id IS NOT NULL;
''',
];
