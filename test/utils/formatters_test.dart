import 'package:abpos/models/product_unit.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ProductUnit unit(String name, double size) => ProductUnit(
    productId: 1,
    unitId: size.toInt(),
    unitName: name,
    conversionRate: size,
    sellingPrice: 0,
  );

  test('stock is shown in the biggest units that fit', () {
    final units = [unit('Tablet', 1), unit('Strip', 10), unit('Box', 100)];
    expect(formatStock(235, units), '2 Box, 3 Strip, 5 Tablet');
    expect(formatStock(0, units), '0 Tablet');
    expect(formatStock(-40, units), '-4 Strip');
    expect(formatStock(-40, const []), '-40');
  });
}
