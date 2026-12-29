import 'package:get/get.dart';
import 'package:abpos/data/repositories/cash_register_repository.dart';
import 'package:abpos/data/repositories/settings_repository.dart';
import 'package:abpos/data/repositories/stock_repository.dart';
import 'package:abpos/models/settings.dart';
import 'package:abpos/services/app_refresh_service.dart';

class SettingsController extends GetxController {
  final SettingsRepository _repository = SettingsRepository();
  final Rx<Settings?> settings = Rx<Settings?>(null);

  @override
  void onInit() {
    super.onInit();
    loadSettings();
  }

  Future<void> loadSettings() async {
    settings.value = await _repository.load();
  }

  Future<void> saveSettings(Settings newSettings) async {
    await _repository.save(newSettings);
    // Reads them again, because the features are not part of what was saved.
    await loadSettings();
  }

  bool get usesBatches => settings.value?.batchStockEnabled ?? false;
  bool get usesCashRegister => settings.value?.cashRegisterEnabled ?? false;

  /// Turning it on makes the stock of each product its first batch. The carts
  /// are emptied, because their prices may change.
  Future<void> setBatchStock(bool isOn) async {
    await StockRepository().setBatchStock(isOn);
    await AppRefreshService.refreshAll();
  }

  /// Throws a [RegisterOpenException] when it is turned off while a register is
  /// open.
  Future<void> setCashRegister(bool isOn) async {
    await CashRegisterRepository().setEnabled(isOn);
    await loadSettings();
  }
}
