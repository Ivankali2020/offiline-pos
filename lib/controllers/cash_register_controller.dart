import 'package:abpos/data/repositories/cash_register_repository.dart';
import 'package:abpos/models/cash_register.dart';
import 'package:abpos/models/register_movement.dart';
import 'package:abpos/utils/date_range.dart';
import 'package:get/get.dart';

/// The open cash register and the closed ones. What it shows changes with every
/// sale, so the page calls [load] when it opens.
class CashRegisterController extends GetxController {
  final CashRegisterRepository _repository = CashRegisterRepository();

  /// The open register, or null.
  final Rxn<CashRegister> open = Rxn<CashRegister>();

  /// What moved in the [open] one, newest first.
  final RxList<RegisterMovement> movements = <RegisterMovement>[].obs;

  /// The closed ones in [dateRange], newest first.
  final RxList<CashRegister> closed = <CashRegister>[].obs;
  final Rx<DateRange> dateRange = DateRange.all.obs;
  final RxBool isLoading = true.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    try {
      final register = await _repository.findOpen();
      movements.assignAll(
        register == null
            ? const []
            : await _repository.findMovements(register.id),
      );
      dateRange.value = dateRange.value.upToDate;
      closed.assignAll(await _repository.findClosed(dateRange.value));
      open.value = register;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> showRange(DateRange range) {
    dateRange.value = range;
    return load();
  }

  /// The suggestion for the next opening.
  Future<double?> findKeptAmount() => _repository.findKeptAmount();

  Future<void> openRegister({required double amount, String? name}) async {
    await _repository.open(amount: amount, name: name);
    await load();
  }

  Future<void> addCashMove({required double amount, String? note}) async {
    await _repository.addCashMove(amount: amount, note: note);
    await load();
  }

  Future<List<RegisterTotal>> findTotals(CashRegister register) =>
      _repository.findTotals(register.id);

  Future<List<RegisterMovement>> findMovements(CashRegister register) =>
      _repository.findMovements(register.id);

  Future<CashRegister> closeRegister(
    CashRegister register, {
    required double counted,
    required double kept,
    String? name,
    String? note,
  }) async {
    final result = await _repository.close(
      register,
      counted: counted,
      kept: kept,
      name: name,
      note: note,
    );
    await load();
    return result;
  }
}
