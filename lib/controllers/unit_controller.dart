import 'package:abpos/data/repositories/unit_repository.dart';
import 'package:abpos/models/unit.dart';
import 'package:get/get.dart';

class UnitController extends GetxController {
  final UnitRepository _repository = UnitRepository();
  final RxList<Unit> units = <Unit>[].obs;
  final RxBool isLoading = true.obs;
  final RxString searchQuery = ''.obs;

  List<Unit> get filteredUnits {
    final query = searchQuery.value.trim().toLowerCase();
    if (query.isEmpty) return units;
    return units
        .where((unit) => unit.name.toLowerCase().contains(query))
        .toList();
  }

  @override
  void onInit() {
    super.onInit();
    loadUnits();
  }

  Future<void> loadUnits() async {
    try {
      units.assignAll(await _repository.findAll());
    } finally {
      isLoading.value = false;
    }
  }

  /// Whether a unit other than [except] has this name.
  bool isNameTaken(String name, {Unit? except}) => units.any(
    (unit) =>
        unit.id != except?.id &&
        unit.name.trim().toLowerCase() == name.trim().toLowerCase(),
  );

  Future<void> addUnit(Unit unit) async {
    await _repository.insert(unit);
    await loadUnits();
  }

  Future<void> updateUnit(Unit unit) async {
    await _repository.update(unit);
    await loadUnits();
  }

  Future<void> deleteUnit(int id) async {
    await _repository.delete(id);
    await loadUnits();
  }
}
