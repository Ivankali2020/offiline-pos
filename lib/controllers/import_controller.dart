import 'dart:io';

import 'package:abpos/data/csv/csv_templates.dart';
import 'package:abpos/data/repositories/import_repository.dart';
import 'package:abpos/models/import_log.dart';
import 'package:abpos/services/app_refresh_service.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';

/// What can be imported from a CSV file. The [key] is used in the import log,
/// in file names and as a key of the translations.
enum ImportType {
  products('products'),
  categories('categories'),
  brands('brands'),
  expenseCategories('expense_categories'),
  expenses('expenses');

  const ImportType(this.key);

  final String key;

  /// The columns of the CSV file.
  List<String> get columns =>
      CsvTemplates.sampleFor(key).split('\n').first.split(',');
}

class ImportController extends GetxController {
  static const _sellerId = 1;

  final _repository = CsvImportRepository();

  final RxBool isBusy = false.obs;
  final RxList<ImportLog> history = <ImportLog>[].obs;

  @override
  void onInit() {
    super.onInit();
    loadHistory();
  }

  Future<void> loadHistory() async {
    history.assignAll(await _repository.findAll());
  }

  /// Writes the sample file to a temporary place and returns its path.
  Future<String> createSample(ImportType type) async =>
      _writeSample(type, await getTemporaryDirectory());

  /// Writes the sample file to the Downloads folder and returns its path.
  Future<String> saveSample(ImportType type) async => _writeSample(
    type,
    Platform.isAndroid
        ? Directory('/storage/emulated/0/Download')
        : await getApplicationDocumentsDirectory(),
  );

  Future<String> _writeSample(ImportType type, Directory directory) async {
    await directory.create(recursive: true);
    final file = File(
      '${directory.path}/${CsvTemplates.filenameFor(type.key)}',
    );
    await file.writeAsString(CsvTemplates.sampleFor(type.key));
    return file.path;
  }

  Future<ImportLog> importFile(ImportType type, String path) async {
    isBusy.value = true;
    try {
      final log = await switch (type) {
        ImportType.products => _repository.importProducts(path, _sellerId),
        ImportType.categories => _repository.importCategories(path, _sellerId),
        ImportType.brands => _repository.importBrands(path, _sellerId),
        ImportType.expenseCategories => _repository.importExpenseCategories(
          path,
        ),
        ImportType.expenses => _repository.importExpenses(path),
      };
      await loadHistory();
      await AppRefreshService.refreshAll();
      return log;
    } finally {
      isBusy.value = false;
    }
  }
}
