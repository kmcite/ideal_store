import 'package:flutter_test/flutter_test.dart';
import 'package:ideal_store/data/models.dart';

void main() {
  test('StoreOrder parses cash sale', () {
    final order = StoreOrder.fromRecord('id', {
      'saleType': 'CASH',
      'total': 10,
      'createdAt': 1,
      'lines': [],
    });
    expect(order.isCashSale, isTrue);
  });
}