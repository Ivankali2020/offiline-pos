# Batch stock and stock movement

Status: **plan only, no code yet** (29 December 2026)

## Context

Today a product has one stock number, one expiry date and one buy price.

- A new purchase replaces the buy price, so old stock is sold with the wrong cost.
- A purchase has no expiry date, so the date of the old stock is lost when you change it.
- Nothing records why the stock changed. If the shelf has 80 and the app says 84, you can't find out where the 4 went.

**Goal:**

1. **Stock movement:** see every change of one product's stock, filtered by date. For all shops.
2. **Batch stock:** each purchase keeps its own expiry date, cost and price. Only for shops that turn it on.

**Your choices:** on/off in Settings · FEFO, and FIFO for products without a date · split price when a sale uses two batches.

---

## 1. What you will see

### Stock movement (always on, phone shops too)

Product detail → **Stock movement**:

```
┌──────────────────────────────┐
│ ‹ Stock movement             │
│   In 100 · Out 40            │
├──────────────────────────────┤
│ [📅] [All] [Today] [This week] [This month]
│ [All] [Sales] [Purchases] [Returns] [Changes]
├──────────────────────────────┤
│ Today                        │
│ Sale                    −40  │
│ 10:24 · INV-1735…    84 left │
│ Purchase               +100  │
│ 09:10 · PUR-2026…   124 left │
│                              │
│ 28 Dec 2026                  │
│ Start                    24  │
└──────────────────────────────┘
```

- The date chips are the ones from Orders (`AppDateChips`). 📅 opens the calendar for any dates.
- Products with variants get one more row of chips: All, M, L, XL.
- Tap a sale, return or purchase to open its order or purchase.
- "In" and "Out" follow the filter.

### Batch stock (only when turned on)

| Page | Change |
|---|---|
| **Settings** | Section **Features**, row **Batch stock**. A tap opens the guide, and the guide has the button **Turn on** |
| **Purchase**, product sheet | Two optional fields: expiry date and batch number |
| **Sell** | Shows the price of the batch that is sold next. Expired stock is not counted |
| **Cart** | A line that uses two prices shows both |
| **Product detail** | List of batches: pieces left, expiry date, cost. **+** adds a batch, tap edits it, "Remove expired" |

Cart line with a split price:

```
Biogesic 500mg            −  4  +
3 Strip × 1,300
1 Strip × 1,500
5,400 Ks
```

### Guide before turning it on

It works like the cash register: Settings → Batch stock → guide → **Turn on**. **Back** leaves it off, and when it is on, the same page has **Turn off**, which asks first. The ⓘ button on the batch list of a product opens the guide again.

The guide has an example for each of the six kinds of shops, as the ⓘ guides do today. Clothes, phone and hardware shops read there that they don't need batches. The texts are in section 8.

Stock movement needs no guide, because it is always on and only shows a list.

### Expiring soon (always on)

Home gets a line **"3 products expire soon"**, only when there are any. It opens Products with a new filter "Expiring". It uses the 30 days of the badge on the product card.

---

## 2. Rules

### Stock

1. `products.stock_quantity` and `variants.stock_quantity` stay the total. Most pages don't change.
2. Every change of a stock number also writes a row in `stock_movements`, in the same transaction.
3. Quantities are in the smallest unit, like the stock. The page shows them as `2 Box, 3 Strip`.
4. A movement has the time when the **stock** changed. A sale saved today with an older sale date is shown today.

### Selling with batches

5. **Order:** earliest expiry date first. Batches without a date come after those, oldest purchase first.
6. **Expired batches can't be sold.** A batch can still be sold on its expiry date.
7. **Price:** each Strip or Box has the price of the first batch it is taken from.
8. **One sale line per price.** Its cost is the average of the pieces in it, so the profit of the sale is exact.

Example: 24 old tablets (cost 100, Strip 1,300) and 100 new ones (cost 120, Strip 1,500). Sell 4 Strips:

| Sale line | Tablets from | Cost of 1 Strip | Profit |
|---|---|---|---|
| 3 Strip × 1,300 | 24 old + 6 new | 1,040 | 780 |
| 1 Strip × 1,500 | 10 new | 1,200 | 300 |
| **5,400 Ks** | | | **1,080** |

### Returns

9. The refund rules don't change, because each sale line still has one price.
10. Returned pieces go back to the batches they came from, **earliest expiry first**. Nobody knows which strip the customer brings back, so the app takes the safe date.
11. Deleting a return takes the pieces out of the same batches again.

### Prices

12. A completed purchase updates the product's prices, as today. The new batch keeps a copy of them.
13. Changing a price **on the product page** changes it for all batches still in stock. Saving without changing the price leaves the batches alone.

### On and off

| Action | What happens |
|---|---|
| **Turn on** | The stock of each product becomes its first batch, with the current price, cost and expiry date |
| **Turn off** | The app works like today. The batches stay in the database, but are not used |
| **Turn on again** | The app compares batches and stock. Missing pieces come off the earliest expiry date. Extra pieces become a new batch |

- Switching empties the carts, because their prices may change. The guide says so before you turn it on or off.
- It is saved at once, without the Save button of Settings. With many products it can take a moment, so the page shows `AppBusy`.
- CSV import uses the same comparison, because it sets the stock directly.
- While batches are on, you change the stock on a **batch**. The stock field of an existing product or variant is read-only.

---

## 3. Database

Tested on a throwaway database made from the current tables: turn on, buy, split sale, return, delete the return, return everything. Stock and batches were equal after each step.

```sql
-- The setting. 0 = simple, 1 = batches
ALTER TABLE settings ADD COLUMN batch_stock_enabled INTEGER NOT NULL DEFAULT 0;

-- Typed on the purchase
ALTER TABLE purchase_products ADD COLUMN batch_number TEXT;
ALTER TABLE purchase_products ADD COLUMN expired_date TEXT;

-- One row for each batch, counted in the smallest unit
CREATE TABLE IF NOT EXISTS product_batches (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  product_id INTEGER NOT NULL,
  variant_id INTEGER,
  purchase_product_id INTEGER,       -- NULL = first stock, or added by hand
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
CREATE INDEX IF NOT EXISTS idx_product_batches_stock
  ON product_batches (product_id, variant_id) WHERE quantity_left > 0;

-- Strip and Box prices of a batch
CREATE TABLE IF NOT EXISTS product_batch_units (
  batch_id INTEGER NOT NULL,
  unit_id INTEGER NOT NULL,
  selling_price REAL NOT NULL DEFAULT 0,
  PRIMARY KEY (batch_id, unit_id),
  FOREIGN KEY (batch_id) REFERENCES product_batches(id) ON DELETE CASCADE,
  FOREIGN KEY (unit_id) REFERENCES units(id)
);

-- Every change of the stock
CREATE TABLE IF NOT EXISTS stock_movements (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  product_id INTEGER NOT NULL,
  variant_id INTEGER,
  batch_id INTEGER,                  -- NULL while batches are off
  type TEXT NOT NULL,
  quantity INTEGER NOT NULL,         -- +100 or -40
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
CREATE INDEX IF NOT EXISTS idx_stock_movements_product
  ON stock_movements (product_id, id);
CREATE INDEX IF NOT EXISTS idx_stock_movements_order_product
  ON stock_movements (order_product_id) WHERE order_product_id IS NOT NULL;
```

**`order_product_batches` from our chat is not needed.** A sale that uses two batches writes two movements, so `stock_movements` already knows which batches to refund.

| `type` | When | Quantity | Chip |
|---|---|---|---|
| `opening` | The update is installed, or a product is created with stock | + | Changes |
| `purchase` | A purchase is added to the stock | + | Purchases |
| `sale` | Checkout | − | Sales |
| `return` | A return goes back to the stock | + | Returns |
| `return_deleted` | That return is deleted | − | Returns |
| `adjust` | Stock or batch edited by hand | + or − | Changes |
| `import` | CSV import | + or − | Changes |
| `expired` | "Remove expired" | − | Changes |

**Existing phones and old backups:** `DBProvider` adds the columns and tables when it opens the database, as it does for units. Together with `stock_movements` it writes one `opening` row for each product and variant that has stock. The new tables don't go into `_requiredBackupTables`, so old backups still restore.

**Expiry date of the product:** while batches are on, `products.expired_date` and `variants.expired_date` are set to the earliest date still in stock. So the badges and "Expiring soon" work the same with and without batches.

---

## 4. Code

### New

| File | What |
|---|---|
| `lib/models/product_batch.dart` | One batch with its unit prices |
| `lib/models/stock_movement.dart` | One movement, its type and the invoice number |
| `lib/utils/batch_split.dart` | Pure function: batches + cart lines → prices, costs and pieces per batch. Used by the cart **and** by the save, so both always agree |
| `lib/data/repositories/stock_repository.dart` | **The only place that changes a stock number.** Changes the total, the batch and the movement together. Also the comparison for on/off and import |
| `lib/data/repositories/stock_movement_repository.dart` | One page of movements and the totals, by product, variant, type and dates |
| `lib/controllers/stock_movement_controller.dart` | Extends `PagedController`, so it loads 50 rows at a time. Its page registers it |
| `lib/pages/product/stock_movement_page.dart` | The page: `AppPage`, `AppDateChips`, `AppChipRow`, `AppDateList`, `AppRecordCard` |
| `lib/pages/product/batch_section.dart`, `batch_form.dart` | Batch list and sheet on the product page |

The guide is `lib/pages/product/batch_guide_page.dart`, built with `AppGuidePage`. The section Features in Settings and the button on the guide page come from [cash_register_plan.md](cash_register_plan.md), which is built first.

### Every place that changes stock today

All of them must go through `StockRepository`:

| Place | Movement |
|---|---|
| `OrderRepository.saveOrderWithProducts` | `sale` |
| `OrderReturnRepository.createOrderReturn` | `return` |
| `OrderReturnRepository.deleteOrderReturn` | `return_deleted` |
| `PurchaseRepository.completePurchase` | `purchase` |
| `ProductRepository.insert`, `update` | `opening`, `adjust` |
| `VariantRepository.insert`, `update`, `syncForProduct` | `opening`, `adjust` |
| `ImportRepository.importProducts` | `import` |

### Also changed

- **`ProductController`**: loads the batches with stock. New `sellableStock` (without expired pieces), used by Sell and `stockForLine`. `availableStock` stays the total.
- **`CartController`**: a cart line stays one line. Its prices come from `batch_split.dart`, and `subTotal` adds them up. Checkout gets one sale line per price.
- **`Settings` and `SettingsPage`**: the new field. There is no `copyWith`, so it must also be passed on in `_save`.
- **`PurchaseLine`, `PurchaseLineForm`, `PurchaseCartController`**: expiry date and batch number.
- **`DBProvider`, `pos_schema.dart`**: section 3, also in `createTables`.
- **`AppRefreshService`, routes, `translations.dart`** (both languages), the ⓘ product guide and `CLAUDE.md`.

---

## 5. Steps

Each step is one commit, and the app works after each one. **Steps 1 and 2 can be released alone.**

1. **Record movements:** `stock_movements`, `StockRepository`, and all places from section 4 use it. Nothing looks different yet.
2. **Stock movement page** with the date, type and variant chips.
3. **Batch tables and the setting:** on, off and on again. Purchases save the expiry date and create batches.
4. **Selling:** FEFO, expired stock blocked, split price in the cart, on the receipt and in the order.
5. **Returns** back to the right batch.
6. **Product page:** batch list, add, edit, remove expired. "Expiring soon" on Home and the filter on Products.
7. **Guide and Settings:** the guide with its button, and the row in Features. Until then only a test build can turn batches on.
8. **Sample pharmacy** with two batches, the ⓘ product guide and `CLAUDE.md`.

**Before step 1:** test units on a real phone and release them. Both features change the same stock code, and a bug is easier to find when only one of them is new.

---

## 6. Things to be careful with

- **Movements start with the update.** Older sales and purchases don't appear, because old stock edits were never saved and the numbers would not add up. The first row is "Start" with the stock of that day.
- **Two prices on one receipt.** A customer may ask why. The cart shows the split before checkout, so staff can explain it.
- **Changing the smallest unit** (Strip → Tablet) changes what the stock counts. The old batches are then closed, and the stock you count again becomes a new batch.
- **Stock below 0:** deleting a return after its pieces were sold again can do this today. The comparison counts that as 0, so the batches never go below 0.
- **Midnight:** a batch can expire between the cart and checkout. The save checks again, and shows an error instead of selling it.

**Not included:**

- choosing the batch by hand when selling
- two expiry dates for one product in the **same** purchase. Use two purchases for now
- expired stock as a loss in Overview
- movements of all products on one page, and export to CSV
- batch barcodes

---

## 7. How to check

1. **Automatic tests**
   - `batch_split.dart`: the example from section 2, no expiry date, expired batch, two units of one product in the cart, a Box from three batches
   - sell, return, delete the return: stock, batches and profit are the same as before
   - after every action the last `stock_after` equals the stock, and the batches add up to it
   - on → sell → off → sell → on again: batches equal the stock
   - an old database and an old backup open, keep all records and get their `opening` rows
2. **`flutter analyze`** has no issues, and both languages have the same keys.
3. **On the emulator, batches off** (phone shop): Sell, Purchase and Settings look like today. Stock movement shows a sale, a purchase, a return and an edit.
4. **On the emulator, batches on** (pharmacy): buy Biogesic twice with different dates and prices, sell 4 Strips, check the cart, the receipt, the refund and the movements.
5. **Guide:** Settings → Batch stock → Back leaves it off. Turn on → the first batches are there and the cart is empty. Turn off asks first.
6. **Date filter:** today, this week, this month and own dates show the right rows and totals.
7. **Look:** Burmese and English, small phone and tablet.

---

## 8. Texts of the guide

Please check the Burmese texts before step 7.

| Part | English | Burmese |
|---|---|---|
| **Title** | About batches | Batch အကြောင်း |
| **Do you need it?** | | **သင့်ဆိုင်အတွက် လိုအပ်ပါသလား။** |
| Useful | Your products expire, or their cost changes often. | သက်တမ်းကုန်ဆုံးရက်ရှိသော သို့မဟုတ် ဝယ်ဈေး မကြာခဏ ပြောင်းသော ပစ္စည်းများ ရောင်းလျှင်။ |
| Not needed | Your products don't expire, such as clothes, phones or tools. | အဝတ်အထည်၊ ဖုန်း၊ ကိရိယာကဲ့သို့ သက်တမ်းမကုန်သော ပစ္စည်းများ ရောင်းလျှင်။ |
| **What does it mean?** | | |
| Batch | The pieces of one purchase, with their own expiry date, cost and price. | တစ်ကြိမ်ဝယ်ယူမှုမှ ပစ္စည်းများ ဖြစ်သည်။ ကိုယ်ပိုင် သက်တမ်းကုန်ဆုံးရက်၊ ဝယ်ဈေးနှင့် ရောင်းဈေး ရှိသည်။ |
| Sold first | The batch that expires first. Without a date, the oldest one. | အရင်ရောင်းမည့် Batch - သက်တမ်း အရင်ကုန်မည့် Batch ဖြစ်သည်။ ရက်စွဲမရှိလျှင် အရင်ဝယ်ထားသော Batch ဖြစ်သည်။ |
| Split price | When a sale uses two batches, each part has its own price. | ဈေးခွဲတွက်ခြင်း - Batch နှစ်ခုမှ ရောင်းရလျှင် အပိုင်းတစ်ခုစီကို ၎င်း၏ဈေးဖြင့် တွက်သည်။ |
| **How to use it** | | |
| 1 | Turn it on. The stock you have now becomes the first batch. | အသုံးပြုမည် ကို နှိပ်ပါ။ ယခုရှိသော လက်ကျန်သည် ပထမဆုံး Batch ဖြစ်လာမည်။ |
| 2 | Type the expiry date in each purchase. | ဝယ်ယူမှုတိုင်းတွင် သက်တမ်းကုန်ဆုံးရက်ကို ထည့်ပါ။ |
| 3 | Sell as usual. The app chooses the batch. | ပုံမှန်အတိုင်း ရောင်းပါ။ Batch ကို အက်ပ်က ရွေးပေးသည်။ |
| 4 | Take expired pieces out of the stock on the product page. | သက်တမ်းကုန်သော ပစ္စည်းများကို ကုန်ပစ္စည်း စာမျက်နှာတွင် လက်ကျန်မှ ဖယ်ရှားပါ။ |
| **Good to know** | | |
| | Expired pieces can't be sold. | သက်တမ်းကုန်သော ပစ္စည်းများကို ရောင်း၍ မရပါ။ |
| | One receipt can show two prices for the same product. | ပြေစာတစ်စောင်တွင် ပစ္စည်းတစ်မျိုးအတွက် ဈေးနှစ်မျိုး ပါနိုင်သည်။ |
| | While batches are on, change the stock on the batch, not on the product. | Batch အသုံးပြုနေစဉ် လက်ကျန်ကို ကုန်ပစ္စည်းတွင် မဟုတ်ဘဲ Batch တွင် ပြင်ပါ။ |
| | You can turn it off at any time. The batches are kept. Turning it on or off empties the cart. | အချိန်မရွေး ရပ်နိုင်သည်။ Batch များကို သိမ်းထားမည်။ ပြောင်းလိုက်လျှင် ဈေးဝယ်လှည်းထဲရှိ ပစ္စည်းများ ရှင်းသွားမည်။ |
| **Buttons** | Turn on / Turn off | အသုံးပြုမည် / အသုံးမပြုတော့ပါ |

**Examples** (one chip for each shop):

| Shop | First batch | Second batch | Sold | Price |
|---|---|---|---|---|
| Pharmacy, Biogesic | 24 Tablet, Mar 2027, Strip 1,300 | 100 Tablet, Dec 2028, Strip 1,500 | 4 Strip | 3 × 1,300 + 1 × 1,500 = **5,400** |
| Grocery, cola | 10 Can, Feb 2027, 1,000 | 48 Can, Aug 2027, 1,200 | 12 Can | 10 × 1,000 + 2 × 1,200 = **12,400** |
| Cosmetics, shampoo | 5 Sachet, Jun 2027, 300 | 60 Sachet, Jan 2029, 350 | 8 Sachet | 5 × 300 + 3 × 350 = **2,550** |
| Clothes, Phones, Hardware | | | | "These products don't expire. You can leave batches off." |
