import 'package:ideal_store/utils/core.dart';

import '../data/models.dart';

/// One line in the counter-sale cart.
class CounterSaleLine {
  const CounterSaleLine({
    required this.productId,
    this.quantity = 1,
    this.unitPrice,
  });

  final String productId;
  final int quantity;
  final double? unitPrice;

  CounterSaleLine copyWith({int? quantity, double? unitPrice}) {
    return CounterSaleLine(
      productId: productId,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
    );
  }
}

/// Counter-sale cart — each field is a [Signal].
class CounterSaleController {
  final lines = Signal<List<CounterSaleLine>>(const []);
  final saleType = Signal<SaleType>(SaleType.cash);
  final customerId = Signal<String?>(null);

  bool get isEmpty => lines.value.isEmpty;

  void reset({String? seedProductId}) {
    lines.value = seedProductId != null
        ? [CounterSaleLine(productId: seedProductId)]
        : const [];
    saleType.value = SaleType.cash;
    customerId.value = null;
  }

  void setSaleType(SaleType type) => saleType.value = type;

  void setCustomerId(String? id) => customerId.value = id;

  void addLine(String productId) => addOrIncrementLine(productId);

  /// Merges duplicate products into one cart line.
  void addOrIncrementLine(String productId) {
    final current = List<CounterSaleLine>.of(lines.value);
    final idx = current.indexWhere((l) => l.productId == productId);
    if (idx >= 0) {
      current[idx] = current[idx].copyWith(
        quantity: current[idx].quantity + 1,
      );
    } else {
      current.add(CounterSaleLine(productId: productId));
    }
    lines.value = current;
  }

  void clearLines() => lines.value = const [];

  int get totalUnits =>
      lines.value.fold<int>(0, (sum, line) => sum + line.quantity);

  void setLineUnitPrice(int index, double? unitPrice) {
    final current = List<CounterSaleLine>.of(lines.value);
    if (index < 0 || index >= current.length) return;
    current[index] = current[index].copyWith(unitPrice: unitPrice);
    lines.value = current;
  }

  void removeLine(int index) {
    final current = List<CounterSaleLine>.of(lines.value);
    if (index < 0 || index >= current.length) return;
    current.removeAt(index);
    lines.value = current;
  }

  void incrementLine(int index) {
    final current = List<CounterSaleLine>.of(lines.value);
    if (index < 0 || index >= current.length) return;
    current[index] = current[index].copyWith(
      quantity: current[index].quantity + 1,
    );
    lines.value = current;
  }

  void decrementLine(int index) {
    final current = List<CounterSaleLine>.of(lines.value);
    if (index < 0 || index >= current.length) return;
    if (current[index].quantity > 1) {
      current[index] = current[index].copyWith(
        quantity: current[index].quantity - 1,
      );
      lines.value = current;
    } else {
      current.removeAt(index);
      lines.value = current;
    }
  }

  List<SaleLineRequest> toSaleRequests() => [
    for (final line in lines.value)
      SaleLineRequest(
        line.productId,
        line.quantity,
        unitPrice: line.unitPrice,
      ),
  ];
}

final CounterSaleController _counterSaleController = CounterSaleController();

CounterSaleController counterSaleController() => _counterSaleController;
