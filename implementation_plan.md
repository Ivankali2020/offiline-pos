# Sell and buy in units: Box, Strip, Tablet

## Context

Today a product has one stock number and one price, so a pharmacy can't sell the same medicine as a Box, a Strip and a loose Tablet. No unit table or column exists in the app.

**Goal:** one product, one stock, several units. Example, Biogesic 500mg:

| Unit | Means | Sell price | Cost |
|---|---|---|---|
| Tablet (base unit) | 1 | 150 Ks | 100 Ks |
| Strip | 10 Tablet | 1,300 Ks | 1,000 Ks |
| Box | 100 Tablet | 12,000 Ks | 10,000 Ks |

- Buy 1 Box for 10,000 → stock **+100**, cost of 1 Tablet = **100**
- Sell 1 Strip → stock **−10**, profit **300**

**Your choices:** ask for the unit when selling · whole numbers now · you count old stock again yourself.

---

## 1. Rules

1. **The base unit is the smallest thing you sell.** `products.stock_quantity`, `buy_price`, `sell_price` and `stock_threshold` always mean 1 base unit.
2. **A sale line** saves the unit name and the conversion rate. Its quantity and price are per sold unit, and `original_buy_price` = base cost × rate, so the profit and refund formulas stay as they are. Stock change = quantity × rate.
3. **A purchase line** saves what the invoice says (`purchase_qty` 5, `purchase_unit_id` Box, price of 1 Box) and, in `quantity`, the base units for the stock (500).
4. **Old lines never change:** if a Box later has 50 instead of 100, old receipts, invoices, returns and profit stay the same.
5. **A product without units works exactly as today**, and its receipt looks the same.
6. **Products with variants can't have units** in this version, because each variant has its own stock.

## 2. Database

```
units              id, name (unique, ignores upper/lower case), created_at, updated_at
products           + base_unit_id      (empty = no units)
product_units      id, product_id, unit_id, conversion_rate REAL, selling_price REAL, barcode
                   unique (product_id, unit_id), only units BIGGER than the base unit
order_products     + unit_name, conversion_rate REAL NOT NULL DEFAULT 1
purchase_products  + purchase_unit_id, purchase_qty   (both empty = no unit)
```

One purchase line of 5 Boxes:

| Column | Value | Meaning |
|---|---|---|
| `purchase_unit_id` | Box | Unit on the invoice |
| `purchase_qty` | 5 | Quantity on the invoice |
| `cost_price`, `sell_price` | 10,000 and 12,000 | Prices of 1 Box |
| `total_cost` | 50,000 | `purchase_qty` × `cost_price` |
| `quantity` | 500 | Base units added to stock |

- `purchase_unit_id` also tells which unit gets the new sell price, and which unit to select at the next purchase.
- A unit used in a purchase can't be deleted, so the invoice can always be checked. After a rename, old purchases show the new name, as they do for products today.
- Files: `lib/data/local/pos_schema.dart`, and `lib/data/local/db_provider.dart` (`createScripts`, plus a new `_ensureUnits` next to `_ensurePaperSizeColumn`). It also upgrades restored backups.
- Don't add the new tables to `_requiredBackupTables`, or old backups are rejected.
- Add Tablet, Capsule, Strip, Box, Bottle, Can and Case **only when the `units` table is first created**, so a unit you delete doesn't come back.

## 3. What you will see

**Units page** (More → Catalog → Units): add, rename, delete. A unit in use can't be deleted.

**Product form**, new section "Units", hidden for products with variants:

```
Base unit        [ Tablet        ▾ ]
Strip  = 10 Tablet      1,300 Ks  ⋮
Box    = 100 Tablet    12,000 Ks  ⋮
[ + Add unit ]
```

- Labels say what is counted: "Stock (Tablet)", "Buy price (Tablet)".
- When you choose a base unit for an existing product, a note says to count the stock, cost and price again in that unit. If you save without changing any of them, the app asks first.

**Sell:** tapping a product with units opens a sheet with each unit, its price and how many are left. Tapping one adds 1 to the cart.

- Strip and Tablet of the same product are two cart lines that **share one stock**.
- Tap the number in the cart to type a quantity, for example 15 tablets.
- After scanning the barcode of a Box, tapping the product adds a Box without asking.

**Purchase:** choose the unit first, then quantity, cost and sell price **of that unit**. The unit of the last purchase of this product is selected, or the biggest one the first time. One line per product, as today.

**Everywhere else**

| Place | Shows |
|---|---|
| Product details | `2 Box, 3 Strip, 5 Tablet` |
| Order, return, order products | `2 Strip × 1,300 Ks` |
| Purchase details and invoice, to check later | `5 Box × 10,000 Ks`. Details also show `= 500 Tablet` |
| Receipts | `2 Strip x 1,300` |
| Best sellers on Home | Quantity in base units, **sorted by sales amount** |

Best sellers changes its order for all products: 100 tablets and 1 bottle can't be compared by count, but their money can.

## 4. Code

**New**, each copying an existing pattern:

| New | Copy from |
|---|---|
| `models/unit.dart`, `unit_repository.dart`, `unit_controller.dart`, `pages/manage/unit_page.dart` (with `isPicker`) | Brand files, `NameForm.show(hasDescription: false)`, `showInUseError` |
| `models/product_unit.dart`, `product_unit_repository.dart` | `VariantRepository.syncForProduct` |
| `pages/product/product_unit_form.dart` | `variant_form.dart` |
| `widgets/unit_picker_sheet.dart` | `variant_picker_sheet.dart` |

Register `UnitController` in `AppBindings` and `AppRefreshService`, and add its route.

**Changed**

- **`ProductController`**: load product units before products, as it does with variants. Add `unitsOf(product)` (base unit first) and `stockLabel(product)`. `_matchesText` also searches unit barcodes.
- **`ProductRepository.delete`**: also deletes `product_units`.
- **`OrderProduct`**: add `unitName`, `conversionRate` and `baseQuantity` (= quantity × rate, rounded). There is no `copyWith`, so every place that rebuilds a line must pass them.
- **`PurchaseProduct`**: add `purchaseUnitId`, `purchaseQty`, `unitName` (read from `units`) and `invoiceQuantity` (= `purchaseQty`, or `quantity` when there is no unit). Purchase pages, invoice and receipt show `invoiceQuantity`.
- **`PurchaseCartController`**: − and + change `purchaseQty`, and `quantity` is worked out again from it.
- **`CartController`**: merge lines by product + variant + **unit**. Check stock against the `baseQuantity` of **all** lines of the product, not only the changed one. Add `setQuantity`.
- **`OrderRepository.saveOrderWithProducts`**: reduce stock by `baseQuantity`.
- **`OrderReturnRepository`**: use quantity × rate in all 4 places that change stock, in both `createOrderReturn` and `deleteOrderReturn`. Refund amounts don't change.
- **`PurchaseRepository.completePurchase`**: stock + `quantity`, as today. `buy_price` = `cost_price` × `purchase_qty` ÷ `quantity`, or `cost_price` when there is no unit. The sell price goes to `product_units` for a bigger unit, and to `products` for the base unit. A price of 0 still keeps the old price. Add `lastUnitId(productId)` for the unit to select. The item count of a purchase must sum `purchase_qty`, or 5 Boxes show as 500 items.
- **`formatForInput`**: at most 2 decimals, because 10,000 ÷ 30 is 333.333….
- **`formatters.dart`**: one function for `2 Strip × 1,300 Ks`, used by all pages in the table above.
- **`ReceiptItem`, `ThermalReceiptWidget`, `ReceiptCard`**: an optional `unit`. Without one, the text is the same as today.
- **`QuantityStepper`**: optional typing, used in the cart and in returns.

## 5. Steps

New branch `feat/product-units` from `redesign/simple-ui`. The app works after each step, and each step is one commit. This plan replaces the old one in `implementation_plan.md`.

1. **Database and Units page**
2. **Products:** form, details, search, stock text
3. **Selling and returns together**, because a sold Strip must come back as 10 Tablets
4. **Purchases**
5. **Best sellers and `CLAUDE.md`**

All new texts go in both English and Burmese.

## 6. Things to be careful with

- **`quantity` means two things:** sold units in `order_products`, base units in `purchase_products`. Write this in `CLAUDE.md`.
- **Conversion rate:** the column can hold decimals, but the form accepts only whole numbers from 2 for now, because stock is whole.
- **The base unit is locked** once a sale or purchase has used a unit of the product. Otherwise old returns would add the wrong stock. Bigger units, rates and prices can still change.
- **Waiting purchases:** a base unit can't be set while a purchase of that product isn't added to stock yet, or its cost would be saved as the cost of 1 Tablet. The app tells you to add or delete that purchase first.
- **Sales made before you added units** have no unit. Returning one adds 1 base unit per item, so correct the stock by hand.
- **CSV import** stays the same. Its stock and prices mean the base unit.
- **Overview → items in stock** counts base units, so the number grows.
- **Don't push to `main`.** A push publishes a release.

**Not included:** decimal quantities, units for variants, units in CSV import.

## 7. How to check

After every step: `flutter analyze` has no issues, and both languages have the same keys.

1. **Upgrade:** run the new SQL on a copy of the database, twice. No rows are lost, a second run changes nothing, and an old backup restores.
2. **Biogesic on the emulator**, checking stock, cost and profit in the database each time:

| Do | Stock | Also check |
|---|---|---|
| Set up units, stock 0 | 0 | |
| Buy 2 Box for 10,000 each, add to stock | 200 | Cost 100. The line has Box, `purchase_qty` 2, `quantity` 200, total 20,000 |
| Sell 1 Strip | 190 | Profit 300 |
| Sell 15 Tablets, typed | 175 | Profit 750 |
| Return the Strip | 185 | Refund 1,300 |
| Delete that return | 175 | Profit 300 again |
| Try to sell 2 Box | 175 | Only 1 fits in the cart |

3. **Shared stock:** with 175 left, 17 Strips and 5 Tablets fit in the cart, and one more Tablet does not.
4. **Old records:** change Strip to 12 and Box to 50 Tablets → the old order and purchase still show the same, and returning the old Strip adds 10.
5. **Nothing else changed:** sell, buy and return a normal product and one with variants. Compare a receipt without units with one from before.
6. **Look:** Burmese and English, small phone and tablet.

No new automated tests: `flutter test` can't run on this Mac until macOS allows `flutter_tester`.
