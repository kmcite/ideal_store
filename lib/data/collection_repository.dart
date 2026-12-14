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
        .map((r) => (id: r['id'] as String, data: Map<String, dynamic>.from(r)))
        .toList();
  }

  Future<String> put({String? id, required Map<String, dynamic> data}) =>
      SharedDatabase.put(_name, data, id: id?.isNotEmpty == true ? id : null);

  /// Atomically upserts records within this collection.
  Future<void> putMany(
    List<({String id, Map<String, dynamic> data})> records,
  ) async {
    if (records.isEmpty) return;
    await SharedDatabase.putMany(
      _name,
      records.map((record) => {...record.data, 'id': record.id}).toList(),
    );
  }

  Future<void> remove(String id) => SharedDatabase.remove(_name, id);

  Future<void> removeAll() => SharedDatabase.removeAll(_name);
}
