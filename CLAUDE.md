# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

AB POS (`abpos`) is an offline-first point-of-sale app built with Flutter. All data lives in an on-device SQLite file. The only network uses are the GitHub update check and TCP receipt printers. Android is the shipping target.

## Commands

```bash
flutter pub get
flutter run
flutter analyze
flutter test
flutter test test/repositories/product_repository_test.dart                                          # one file
flutter test test/repositories/product_repository_test.dart --plain-name 'insert and find product'   # one test
flutter build apk --release --split-per-abi
dart run flutter_launcher_icons        # after changing assets/images/logo.jpeg
```

Android builds need Java 21. Release builds are signed from `android/key.properties` and `android/keystore/release.jks`, both git-ignored; CI recreates them from secrets.

**Every push to `main` ships a release.** `.github/workflows/release.yml` builds the APKs and publishes GitHub Release `v1.0.<run_number>`, which installed apps then offer as an update. The version comes from the run number, not from `pubspec.yaml`. The workflow does not run analyze or tests.

## After every UI or flow change

Do both as part of the same change, before calling it done:

1. **Update the user guide.** Change the chapter in `guide/` (Burmese, short steps) that describes the page or flow, and `README.md` if a chapter or section is added, renamed or removed. If a screenshot no longer matches, retake it, or tell the user which ones are out of date when no phone is connected. Change the `…guide_` texts of the info pages too when a rule changes.
2. **Update the release notes.** They are the `body:` of the "Create GitHub Release" step in `.github/workflows/release.yml`, and installed apps show them on `UpdatePage` as plain text. Write short `- ` lines in simple Burmese about what the shop will notice: no Markdown, file names or code words. List everything since the last push to `main`: add to notes that are not pushed yet, and replace those that are (`git diff origin/main -- .github/workflows/release.yml`).

## Architecture

The layers are `pages/` → `controllers/` (GetX) → `data/repositories/` → `DBProvider.instance` (sqflite). Models are immutable classes with hand-written `fromMap`/`toMap`; there is no code generation. They have no `copyWith`, so an update rebuilds the whole object, and a new field must be added at each place that does so.

### Startup and state

The app starts on `SplashPage` (route `/splash`), which awaits `AppBindings.initServices()` and then opens Home. That call opens the database and registers most controllers with `permanent: true`, so none exists before Home. Pages use `Get.find`. The exceptions are `OrderReturnController`, `OrderProductController`, `BackupController`, `ImportController` and `SampleDataController`, which their pages register with `Get.put`.

The launch screen of Android shows the logo in the place and size of `SplashPage` (160 dp), so that the animation starts from it: `launch_background.xml`, and `values-v31/styles.xml` for Android 12 and newer. `drawable-xxxhdpi/splash_logo.webp` is a copy of `assets/images/logo_mark.webp`, so change both together.

Controllers load whole tables into `Rx` lists and filter in memory through `filteredX` getters. Orders and Order Products grow with every sale, so their controllers extend `PagedController` instead: it loads 50 rows at a time while the user scrolls, and the search, the dates and the totals are done in SQL (`order_filter.dart`). Its `items` are only the rows loaded so far, so never sum or search them; read one order with `OrderController.findOrder`. Nothing observes the database, so a write must explicitly reload every affected controller. Controllers that a list or the dashboard reads from have an `isLoading` flag, which is true until the first load is done. `AppRefreshService.refreshAll()` reloads everything and is used after returns, CSV imports, restores and resets. It also clears the sale and purchase carts. Add new controllers to it by hand.

Routes are declared in `routes/app_routes.dart` and mapped in `routes/app_pages.dart`. `MainShell` (route `/`) holds the five tabs: Home, Sell, Products, Orders and More. Every page without a tab is linked from `MorePage`.

The language (`LanguageService`) and the font (`FontService`) are stored with `shared_preferences`, not in the database.

### Database

- **Migrations:** there is no `onUpgrade`, and bumping `version` does nothing for existing installs. To add a column, update `pos_schema.dart` and also add an idempotent `ALTER TABLE` in an `_ensure…` method called from `DBProvider._openDatabaseAtPath`. That path also runs on restored backups, so older backups get upgraded too.
- **Units:** the first units (Tablet, Strip, Box, …) are inserted only together with their table, so that a deleted one does not come back.
- **New tables:** add the script to `createTables` in `pos_schema.dart`, and create it for existing installs with `CREATE TABLE IF NOT EXISTS`, as `_ensureLogTables` does. Adding it to `_requiredBackupTables` makes restore reject backups made before the table existed.
- **New databases are empty:** they get only the rows of `_seedDefaults`. Releases before the sample shops filled every install with the data of a demo pharmacy, so many phones still have it.
- **Sample shops:** "Try with sample data" on `MorePage` fills an empty shop with one of the six businesses in `data/sample/sample_shops.dart`. `SampleDataService` holds the sales, returns, purchases and expenses that all of them share, and saves everything through the repositories, so that the money and stock rules hold. It refuses a shop with data. Only test builds may delete that first (`SampleDataController.canReplace`). `test/sample_data_test.dart` checks each shop, also that one product is low and one is out of stock.
- **Spelling:** the expense tables and columns are really named `expanses`, `expanse_categories` and `expanse_category_id`. Dart code uses `expense`.
- **Dates** are text. Rows of the old demo data use `yyyy-MM-dd HH:mm:ss` and the app writes ISO 8601 with a `T`, so compare days with `substr(created_at, 1, 10)`. To sort or filter orders by time use `orderTime` from `order_filter.dart`: `idx_orders_time` is an index on exactly that expression, and SQLite ignores it for any other.
- **Single seller:** `seller_id` is hard-coded to 1 throughout.

### Money and stock rules

These are spread over several repositories and must stay consistent:

- `order_products.profit` is the **line total**, `(price - original_buy_price) * quantity`. Do not multiply by quantity again. It ignores the discount of the order, so to show or sum profit use `netProfit` with `paidShares` from `data/repositories/paid_shares.dart`.
- **Only `StockRepository` changes a stock number.** It changes the product or the variant row (if `variant_id` is set), the batch and `stock_movements` together, in the transaction of the caller. A form that saves the number itself calls `recordSaved` with the stock before it. The last `stock_after` of a product is always its stock.
- `OrderRepository.saveOrderWithProducts` writes the order and reduces stock in one transaction, clamped at 0.
- `PurchaseRepository.completePurchase` is what adds purchased stock; saving a purchase does not. It also copies the line's `cost_price` and `sell_price` to `buy_price` and `sell_price`, except when they are 0. For a bigger unit the cost is divided by its size and the sell price goes to `product_units`.
- `purchases.paid_amount` is what was paid at once plus the later payments in `purchase_payments`, and `due_amount` is the rest. Change them only through `PurchaseRepository.addPayment` and `deletePayment`.
- Returns rewrite the original sale: `OrderReturnRepository` lowers `orders.total_price` and the line's `quantity` and `profit`. Orders therefore already show amounts net of returns. `deleteOrderReturn` must reverse each of those changes.
- A refund is what was paid for the products, so an order discount lowers it, and it never exceeds what the order has left. The delivery fee and the tax are not refunded. `RefundTerms` holds the rule; `createOrderReturn` applies it to the stored order and ignores amounts from the page.
- `orders.tax` is the tax of a sale in percent and `tax_price` the amount. `settings.tax_rate` is only the default for the next sale, so read `CartController.taxRate`. While it is 0 the checkout does not ask for a tax. Pages and receipts leave a tax of 0 out. Purchases have no tax.
- `products.stock_quantity`, `buy_price`, `sell_price` and `stock_threshold` count the base unit (`products.base_unit_id`, the smallest unit, or null). `product_units` holds only the bigger units, with their size (`conversion_rate`), price and barcode. Read them all through `ProductController.unitsOf`, base unit first. Products with variants have no units.
- `quantity` means two things. In `order_products` it counts the sold unit, like the prices and the profit, and the stock changes by `quantity * conversion_rate` (`OrderProduct.baseQuantity`). In `purchase_products` it counts base units, and `purchase_qty` with `purchase_unit_id` is what the invoice says, like `cost_price` and `sell_price`; show `invoiceQuantity`.
- Lines keep their own copy of the unit, so changing a unit does not change old sales, returns or purchases. The base unit itself cannot change once a line uses a unit or while a purchase waits for the stock (`ProductUnitRepository.findBaseUnitBlock`).
- Cart lines of one product in different units share its stock: use `CartController.maxQuantity` and `stockTakenFrom`.
- Products with variants are saved with price and stock of 0 on the product row; the real values are in `variants`. Read stock through `ProductController.availableStock` (everything) or `sellableStock` and `stockForLine` (without expired batches), not `product.stockQuantity`. Both pickers ask for the variant with `VariantPickerSheet`.
- Edit variants with `VariantRepository.syncForProduct`, which keeps their ids. Orders and purchases reference those ids, so a variant with history cannot be deleted (`VariantInUseException`).
- Products point to attribute values through `product_attribute_values`, but variants keep theirs as JSON text in `variants.attributes`, which no foreign key protects. Check `AttributeRepository.isAttributeUsed` or `isValueUsed` before deleting one.
- `expanses.transaction_type` is `expense`, `capital` or `drawing`, and dashboard totals treat them differently.

### Optional features

Batch stock and the cash register are off until the shop turns them on: Settings → Features → the guide of the feature → "Turn on". `Settings.toMap` leaves their two columns out, so that saving the Settings form never changes them; use `SettingsController.setBatchStock` and `setCashRegister`. The reasons behind the rules are in `batch_stock_plan.md` and `cash_register_plan.md`.

**Batch stock**

- `products.stock_quantity` and `variants.stock_quantity` stay the total. `product_batches.quantity_left` adds up to it while the feature is on; `StockRepository._settle` repairs that after every change, when it is turned on again and after an import. While it is off, the batches are neither used nor kept up to date.
- The batch that expires first is sold first, those without a date come last, and expired ones are never sold. `products.expired_date` is the earliest date in stock.
- `splitByBatch` in `utils/batch_split.dart` gives the prices, both in the cart (`CartController.saleLines`) and in `saveOrderWithProducts`. A cart line that uses two prices becomes two `order_products`. The save takes the unsplit cart lines and throws a `StockChangedException` when its total is not the one that the customer saw.
- `stock_movements.batch_id` is the only place that knows which batches a sale used. Returns need it.
- Changing a price on the product changes it in all batches with stock.

**Cash register**

- `payments.is_cash` marks the one cash method. Its name is always stored as `Cash`, because expenses store the name of their method. Show `payment.label`, which translates it.
- Everything that moves money calls `CashRegisterRepository.record` or `remove` in its own transaction. Both do nothing while no register is open, and a closed register never changes.
- Never show what should be in the drawer before it was counted.

### Printing

Receipts are printed as images, not ESC/POS text. `services/receipt_builder.dart` fills a `ThermalReceiptWidget` for a sale, a purchase or a test, and `printReceipt` in `services/receipt_print_service.dart` captures it with the `screenshot` package, converts it with `compileReceiptPayload` and sends it to the default printer of the Printers page. It tells the user when that fails.

`PrinterAddress.tryParse` decides from the stored address how to send: `host` or `host:port` (default port 9100) is a network printer, reached over a TCP socket, and a MAC address is a Bluetooth printer. Don't rely on `printers.type`: old rows can say `bluetooth` or `usb` next to an IP address.

`BluetoothPrinterService` uses `flutter_classic_bluetooth` for the permissions, the search and the pairing, but sends receipts through our own `BluetoothPrintChannel.kt`, because the package writes on the main thread and a printer without paper would freeze the app. Bluetooth works on Android only.

`settings.paper_size` (58 or 80, `ReceiptPaper` in Dart) sets the width of the receipt image. One logical pixel is one dot of the printer: 384 on 58 mm, 576 on 80 mm.

`PrinterRepository` keeps exactly one printer the default as long as there are any.

### In-app updates

`UpdatePage` shows the state of `UpdateController`, and `MainShell` offers an update that was downloaded before the last restart. `UpdateService` reads this repo's GitHub releases and compares versions with the installed one. It downloads the first `.apk` asset it finds, without checking the device ABI, although CI publishes one APK per ABI.

## UI conventions

- All user-facing text goes through `'key'.tr`. Add each key to both `en_US` and `my_MM` in `lib/data/translations.dart`; the two maps currently have identical keys. The default locale is Burmese (`my_MM`).
- Every page uses the same parts: `AppPage` for the frame (title, search, actions, + button, one main button in `bottomBar`), `AppCard`, `AppSection`, `AppListTile`, `AppRecordCard` and `AppLinkGroup` for content, `AppChoiceCards` for a choice of two or three, `AppBottomSheet.show` for sheets, `confirmAction` and `confirmDelete` for questions, and the fields in `widgets/form/`.
- While data loads, a page shows grey shapes, not a spinner or an empty state: pass `isLoading` to `AppListView`, `AppDateList` and `AppSummary`, and wrap anything else in `AppLoading` with a `Skeleton…` widget from `widgets/app_loading.dart`.
- Getters like `filteredX` run on every build, so do not parse a date per row there. Filter `created_at` texts with `DateRange.toTextFilter`.
- `Text` gets the chosen font from the theme. A style that replaces the one around it (`textStyle` of a button, a `TextPainter`) needs `.withAppFont(context)`. Receipts always use `monospace`.
- The info button (`AppGuideButton`) opens a guide built with `AppGuidePage`: `ProductGuidePage` from the product form, `CatalogGuidePage` from Brands and Categories, `UnitGuidePage` from Units, `AttributeGuidePage` from Attributes, and `BatchGuidePage` and `CashRegisterGuidePage`, which also turn their feature on and off. They state rules of the app, so change their `…guide_` texts when those rules change.
- The user guide is in Burmese only: `README.md` holds the contents and `guide/` one file per chapter. GitHub shows them, and the app shows the same files on `ManualPage` (More → User guide) through `utils/manual_markdown.dart`, which knows only the Markdown that they use. A new picture folder needs a line in `pubspec.yaml`. `test/pages/manual_test.dart` checks every chapter, link and picture.
- Colours, spacing and text styles come from `theme/app_theme.dart`; amounts and dates from `utils/formatters.dart`. No subtitles, gradients or shadows.

## Tests

Tests run on in-memory or temp-file SQLite through `sqflite_common_ffi`, injected with `DBProvider.instance.setTestDatabase(db)`. That call skips the `_ensure…` migrations, so the test schema must already be complete. Build it from `createTables` and `createIndexes` in `pos_schema.dart`, as `openShopTestDatabase` in `test/shop_test_database.dart` does. That file also has short helpers to add a product, buy and sell. Don't run two `flutter test` commands in one folder at the same time: both write to `build/native_assets`.

Some existing tests use their own copied `CREATE TABLE` statements, which are out of date: `product_repository_test.dart` lacks `products.expired_date`, and the dashboard expense test in `scratch_db_test.dart` lacks `expanses.transaction_type` and expects per-unit profit.

## Agent skills

`.agents/skills/` holds Dart and Flutter how-to guides from `dart-lang/skills` and `flutter/agent-plugins`, pinned by `skills-lock.json`. They are generic; where they conflict with this file (routing, architecture, serialization), follow the existing code.
