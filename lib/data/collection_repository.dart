import 'package:shared_database/shared_database.dart';

import 'collections.dart';

final productsRepository = CollectionRepository(Collection.products);

final customersRepository = CollectionRepository(Collection.customers);

final ordersRepository = CollectionRepository(Collection.orders);

final bulksRepository = CollectionRepository(Collection.bulks);

final paymentsRepository = CollectionRepository(Collection.payments);

class CollectionRepository {
  CollectionRepository(this.collection);

  final Collection collection;

  String get _name => collection.name;

  Future<void> ensureCollection() => SharedDatabase.ensureCollection(_name);

  Future<List<({String id, Map<String, dynamic> data})>> getAll() async {
    final records = await SharedDatabase.getAll(_name);
    return records
        .map((r) => (id: r.id, data: Map<String, dynamic>.from(r.data)))
        .toList();
  }

  Future<String> put({String? id, required Map<String, dynamic> data}) =>
      SharedDatabase.put(_name, data, id: id?.isNotEmpty == true ? id : null);

  Future<void> remove(String id) => SharedDatabase.removeById(_name, id);

  Future<void> removeAll() => SharedDatabase.removeAll(_name);

  /// Emits whenever the collection snapshot changes ([SharedDatabase] polling).
  Stream<void> watchChanges() =>
      SharedDatabase.watchCollection(_name).map((_) {});
}