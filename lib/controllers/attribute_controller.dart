import 'package:abpos/data/repositories/attribute_repository.dart';
import 'package:abpos/models/attribute.dart';
import 'package:abpos/models/attribute_value.dart';
import 'package:get/get.dart';

class AttributeController extends GetxController {
  final AttributeRepository _repository = AttributeRepository();
  final RxList<Attribute> attributes = <Attribute>[].obs;
  final RxBool isLoading = true.obs;
  final RxString searchQuery = ''.obs;

  /// The values of every attribute, by its id.
  final RxMap<int, List<AttributeValue>> _values =
      <int, List<AttributeValue>>{}.obs;

  List<AttributeValue> valuesOf(Attribute attribute) =>
      _values[attribute.id] ?? const [];

  /// Finds attributes by their name or by one of their values.
  List<Attribute> get filteredAttributes {
    final query = searchQuery.value.trim().toLowerCase();
    if (query.isEmpty) return attributes;
    return attributes.where((attribute) {
      return attribute.name.toLowerCase().contains(query) ||
          valuesOf(
            attribute,
          ).any((value) => value.value.toLowerCase().contains(query));
    }).toList();
  }

  @override
  void onInit() {
    super.onInit();
    loadAttributes();
  }

  Future<void> loadAttributes() async {
    try {
      final items = await _repository.findAll();
      _values.assignAll(await _repository.findValues());
      attributes.assignAll(items);
    } finally {
      isLoading.value = false;
    }
  }

  Future<List<AttributeValue>> loadValuesForAttribute(int id) {
    return _repository.findValuesByAttributeId(id);
  }

  Future<bool> isAttributeUsed(int id) => _repository.isAttributeUsed(id);

  Future<bool> isValueUsed(int id) => _repository.isValueUsed(id);

  Future<void> saveAttribute(
    Attribute attribute, {
    required List<AttributeValue> values,
    required List<int> removedValueIds,
  }) async {
    await _repository.save(
      attribute,
      values: values,
      removedValueIds: removedValueIds,
    );
    await loadAttributes();
  }

  Future<void> deleteAttribute(int id) async {
    await _repository.delete(id);
    await loadAttributes();
  }
}
