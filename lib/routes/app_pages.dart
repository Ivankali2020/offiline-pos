import 'package:get/get.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/pages/main_shell.dart';
import 'package:abpos/pages/cart/checkout_page.dart';
import 'package:abpos/pages/order/order_history_page.dart';
import 'package:abpos/pages/order/order_product_list_page.dart';
import 'package:abpos/pages/order_return/order_return_page.dart';
import 'package:abpos/pages/order_return/order_return_form_page.dart';
import 'package:abpos/pages/purchase/purchase_create_page.dart';
import 'package:abpos/pages/purchase/purchase_history_page.dart';
import 'package:abpos/pages/purchase/purchase_product_picker_page.dart';
import 'package:abpos/pages/cash_register/cash_register_guide_page.dart';
import 'package:abpos/pages/cash_register/cash_register_page.dart';
import 'package:abpos/pages/product/batch_guide_page.dart';
import 'package:abpos/pages/product/product_form_page.dart';
import 'package:abpos/pages/product/product_detail_page.dart';
import 'package:abpos/pages/product/product_guide_page.dart';
import 'package:abpos/pages/product/product_list_page.dart';
import 'package:abpos/pages/product/stock_movement_page.dart';
import 'package:abpos/pages/settings/settings_page.dart';
import 'package:abpos/pages/settings/update_page.dart';
import 'package:abpos/pages/manage/brand_page.dart';
import 'package:abpos/pages/manage/catalog_guide_page.dart';
import 'package:abpos/pages/manage/category_page.dart';
import 'package:abpos/pages/manage/attribute_form_page.dart';
import 'package:abpos/pages/manage/attribute_guide_page.dart';
import 'package:abpos/pages/manual/manual_chapter_page.dart';
import 'package:abpos/pages/manual/manual_page.dart';
import 'package:abpos/pages/manage/attribute_page.dart';
import 'package:abpos/pages/manage/payment_page.dart';
import 'package:abpos/pages/manage/supplier_page.dart';
import 'package:abpos/pages/manage/unit_guide_page.dart';
import 'package:abpos/pages/manage/unit_page.dart';
import 'package:abpos/pages/expense/expense_category_page.dart';
import 'package:abpos/pages/expense/expense_chart_page.dart';
import 'package:abpos/pages/expense/expense_page.dart';
import 'package:abpos/pages/settings/backup_page.dart';
import 'package:abpos/pages/settings/import_page.dart';
import 'package:abpos/pages/splash/splash_page.dart';
import 'package:abpos/pages/manage/printer_page.dart';
import 'package:abpos/pages/dashboard/overview_page.dart';

abstract class AppPages {
  static const initial = AppRoutes.splash;

  static final routes = [
    GetPage(name: AppRoutes.splash, page: () => const SplashPage()),
    GetPage(
      name: AppRoutes.home,
      page: () => const MainShell(),
      // Only the splash screen opens it.
      transition: Transition.fadeIn,
    ),
    GetPage(name: AppRoutes.productList, page: () => const ProductListPage()),
    GetPage(
      name: AppRoutes.productDetail,
      page: () => const ProductDetailPage(),
    ),
    GetPage(name: AppRoutes.productForm, page: () => const ProductFormPage()),
    GetPage(name: AppRoutes.productGuide, page: () => const ProductGuidePage()),
    GetPage(
      name: AppRoutes.stockMovement,
      page: () => const StockMovementPage(),
    ),
    GetPage(name: AppRoutes.batchGuide, page: () => const BatchGuidePage()),
    GetPage(name: AppRoutes.checkout, page: () => const CheckoutPage()),
    GetPage(name: AppRoutes.orders, page: () => const OrderHistoryPage()),
    GetPage(
      name: AppRoutes.orderProducts,
      page: () => const OrderProductListPage(),
    ),
    GetPage(name: AppRoutes.orderReturns, page: () => const OrderReturnPage()),
    GetPage(
      name: AppRoutes.orderReturnCreate,
      page: () => const OrderReturnFormPage(),
    ),
    GetPage(name: AppRoutes.purchases, page: () => const PurchaseHistoryPage()),
    GetPage(
      name: AppRoutes.purchaseCreate,
      page: () => const PurchaseCreatePage(),
    ),
    GetPage(
      name: AppRoutes.purchaseProductPicker,
      page: () => const PurchaseProductPickerPage(),
    ),
    GetPage(name: AppRoutes.suppliers, page: () => const SupplierPage()),
    GetPage(name: AppRoutes.payments, page: () => const PaymentPage()),
    GetPage(name: AppRoutes.cashRegister, page: () => const CashRegisterPage()),
    GetPage(
      name: AppRoutes.cashRegisterGuide,
      page: () => const CashRegisterGuidePage(),
    ),
    GetPage(name: AppRoutes.backup, page: () => const BackupPage()),
    GetPage(name: AppRoutes.settings, page: () => const SettingsPage()),
    GetPage(name: AppRoutes.brands, page: () => const BrandPage()),
    GetPage(name: AppRoutes.units, page: () => const UnitPage()),
    GetPage(name: AppRoutes.categories, page: () => const CategoryPage()),
    GetPage(name: AppRoutes.catalogGuide, page: () => const CatalogGuidePage()),
    GetPage(name: AppRoutes.unitGuide, page: () => const UnitGuidePage()),
    GetPage(
      name: AppRoutes.attributeGuide,
      page: () => const AttributeGuidePage(),
    ),
    GetPage(name: AppRoutes.attributes, page: () => const AttributePage()),
    GetPage(
      name: AppRoutes.attributeForm,
      page: () => const AttributeFormPage(),
    ),
    GetPage(
      name: AppRoutes.expenseCategories,
      page: () => const ExpenseCategoryPage(),
    ),
    GetPage(name: AppRoutes.expenses, page: () => const ExpensePage()),
    GetPage(
      name: AppRoutes.expenseCharts,
      page: () => const ExpenseChartPage(),
    ),
    GetPage(name: AppRoutes.csvImport, page: () => const ImportPage()),
    GetPage(name: AppRoutes.printers, page: () => const PrinterPage()),
    GetPage(name: AppRoutes.update, page: () => const UpdatePage()),
    GetPage(name: AppRoutes.overview, page: () => const OverviewPage()),
    GetPage(name: AppRoutes.manual, page: () => const ManualPage()),
    GetPage(
      name: AppRoutes.manualChapter,
      page: () => const ManualChapterPage(),
    ),
  ];
}
