# Simple UI redesign: one design for every page

## Context

The app is hard to use because every page draws its own design. The parts are copied, not shared:

| Today | Count |
|---|---|
| Pages with their own coloured gradient banner | 15 |
| Copies of the same `_SearchField` | 10 |
| Files that draw their own card shadow | 32 |
| Different corner sizes / hard-coded colours | 12 / 30+ |
| "Delete?" sheets written by hand | 12 |
| Date filter sheets that do the same thing | 4 (about 1,200 lines) |
| Screens needed to make one sale | 4 |

**Goal:** a simple, calm app where every page looks the same, there are no subtitles, and pages are built from shared parts.

**Your choices:** bottom bar, one-line summary in the header, 2-screen sale, teal.

---

## 1. Design rules (used everywhere)

- **Colour:** teal `#0F766E` for main actions. Green, orange and red only for status. No gradients, no shadows.
- **Card:** white, corner 12, thin border.
- **Text:** 4 sizes (18 title, 15 main, 13 detail, 12 badge) and 2 weights.
- **Space:** 8, 12 or 16 only.
- **No subtitles**, on phone or tablet. A page has a title; a card has at most one detail line.
- **One main button per page**, at the bottom.
- **Money:** always `12,000 Ks`. Today it is a mix of `MMK` and `Ks`.

## 2. The new header (replaces `CustomAppBar` + banner)

`AppPage` replaces **both** `AppScaffold` and `CustomAppBar`. The banner becomes one line under the title. Height stays 56.

```
┌─────────────────────────┐
│ ‹ Orders        🔍  ⚙   │
│   24 orders · 480,000 Ks│
├─────────────────────────┤
```

```dart
AppPage(
  title: 'orders'.tr,
  summary: Obx(() => AppSummary(...)),            // optional
  search: AppSearch(hint: ..., onChanged: ...),   // optional
  actions: [Obx(() => AppFilterButton(count: ..., onPressed: ...))],
  body: ...,
)
```

- The back arrow appears by itself when there is a page to go back to.
- Search opens and closes inside the header, so pages no longer need `_showSearch`, a controller and `_SearchField`.

## 3. Shared parts

New code goes in `lib/theme/`, `lib/utils/` and `lib/widgets/`.

| New part | Replaces |
|---|---|
| `theme/app_theme.dart` | Colours, corners, input and button styles inside pages |
| `utils/formatters.dart` | 18 `NumberFormat`s and 61 hard-coded `MMK`s. Uses `SettingsController` currency |
| `AppPage`, `AppSearch`, `AppSummary` | `AppScaffold`, `CustomAppBar`, `_SearchField`, all banners and `_OverviewTile` |
| `AppCard`, `AppSection` | `_SectionCard`, `_SectionHeader`, `_buildSectionCard`, `_HeroCard` |
| `AppListTile` with a ⋮ menu for Edit/Delete | `_CrudCard`, `_SupplierCard`, `_PaymentCard`, `_PrinterCard`, `_OrderHistoryCard`, … |
| `ProductCard` | 3 product cards: product list, sale, purchase |
| `AppBadge`, `AppEmptyState` | `_MetaPill`, `_StatusBadge`, `_InfoChip`, all `_Empty…` widgets |
| `AppFilterButton`, `AppActiveFilters` | Copied filter badges and 4 `_ActiveFilterBar`s |
| `DateFilterSheet` + one `DateRangePreset` | 4 date filter sheets and 3 identical enums in the controllers |
| `confirmDelete(...)` | 12 delete sheets |

**Keep and reuse:** `AppBottomSheet` (merge `CustomFormSheet` into it), `AppBottomActionBar`, `CustomTextField`, `CustomDropdownField`, `FormActionButtons`, `MasonryGridView`, `VariantPickerSheet`, `BarcodeScannerButton`.

## 4. Navigation

`MainShell` becomes route `/` and holds 5 tabs. On wide screens the bar becomes a side rail. The old drawer is removed.

| Tab | Shows |
|---|---|
| **Home** | Sales, profit and expenses with a date filter, then the chart. The 14 shortcut tiles go away |
| **Sell** | New sale screen |
| **Products** | Product list |
| **Orders** | Order history |
| **More** | Everything else in 4 groups: Catalog, Purchasing, Money, System |

- Back on another tab returns to Home first.
- "Check for update" moves to More, with a dot when an update is ready.
- **Safety:** the Dashboard has a button that **deletes all data and loads demo data**. It will show only in debug builds. "Adjust profit" moves to Settings.

## 5. New sale flow

```
Sell: products + search + scan   →   Checkout: payment, discount, + Customer   →   Receipt
      bottom: 3 items · 25,000 Ks
```

- `sale_details_page.dart`, `cart_page.dart` and `product_picker_page.dart` become one `sell_page.dart`.
- Tapping the total opens the cart as a sheet. On tablets the cart is always open on the right.
- Customer name, phone and date move to a closed "+ Customer" section in Checkout.
- **Bug to fix here:** the sale date picked today is never saved; every order gets the current time. Make `CartController.saleDate` empty by default (meaning "now") and pass it to `OrderController.checkout`.

## 6. Four page templates

| Template | Layout | Pages |
|---|---|---|
| **List** | Header + summary → filters → `AppListTile`s → + button | Orders, purchases, returns, sold items, expenses, brands, categories, attributes, suppliers, payments, printers |
| **Form** | Header → `AppSection`s → one button at the bottom | Product, attribute, return, purchase, checkout, settings |
| **Detail** | Header with actions → `AppSection`s | Product, order, purchase, return |
| **Hub** | Header → grouped links | More, backup, import |

Popup forms (brand, supplier, expense…) stay as sheets, without subtitles.

---

## 7. Steps

The app must work after every step. Each step is one commit.

0. **Setup:** new branch `redesign/simple-ui` from `fix/sell-product-variants`. Copy this plan into the empty `implementation_plan.md` in the repo.
1. **Base:** theme, formatters and shared parts. Use the theme in `app_shell.dart`.
2. **Navigation:** `MainShell`, Home and More. Remove the drawer.
3. **Sale:** `sell_page.dart`, cart sheet, Checkout.
4. **List pages:** start with `brand_page.dart` (simplest) and `order_history_page.dart` (filters + summary). Check these two with you, then do the rest the same way.
5. **Forms and details:** split the largest files, `product_form_page.dart` and `expense_page.dart` (about 1,490 lines each). Move the printing code that is repeated in 3 pages into one `ReceiptPrintService`.
6. **Clean up:** delete old widgets, unused subtitle texts, commented-out code and unused routes. Move hard-coded English text ("Clear All", "Add Payment") to both languages. Update `CLAUDE.md`.

## 8. Things to be careful with

- **Shared search:** all product screens use the same `ProductController.searchQuery` and filters. With tabs, typing in Sell would also filter Products. Sell and the purchase picker need their own search, through a new `ProductController.searchProducts(query)`.
- **Tabs and + buttons:** give the floating button no hero tag, or opening a page can crash when two tabs have one.
- **Picker mode:** brands and categories also open as pickers from the product form (`isPicker`, returns a result). Supplier supports it too. Keep this working.
- **Printed receipts must not change:** do not edit `ThermalReceiptWidget` or `compileReceiptPayload`.
- **No change** to the database, repositories or stock and profit rules.
- **Do not push to `main`** until everything is checked. A push publishes a release to users.

**Not in this plan (found while reading):** saving a product in the edit form clears its description, supplier and low-stock limit. This should be a separate fix.

## 9. How to check

After every step: `flutter analyze` shows no issues, then `flutter run` on an Android phone.

1. **Look:** every page has the same header, no subtitles, and nothing is cut off. Check in Burmese and English, on a small phone and a tablet.
2. **Sale:** sell a normal product and a variant → the total, stock and receipt are right → back returns to an empty Sell tab.
3. **Sale date:** choose yesterday → the order shows yesterday.
4. **Tabs:** search in Sell → the Products tab is not filtered.
5. **Lists:** add, edit, delete, search and filter in brands, suppliers and expenses.
6. **Other flows:** complete a purchase, make a return, pick a brand from the product form, back up and restore.
7. **Print:** the test receipt looks the same as before.

No new automated tests. The existing ones cannot run on this Mac until macOS allows Flutter's `flutter_tester`.
