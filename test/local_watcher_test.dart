import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ideal_store/business/local_watcher.dart';
import 'package:ideal_store/business/store_controller.dart';
import 'package:ideal_store/data/collection_repository.dart';
import 'package:ideal_store/data/collections.dart';
import 'package:ideal_store/data/models.dart';
import 'package:ideal_store/data/preferences_repository.dart';

class _FakeCollectionRepository extends CollectionRepository {
  _FakeCollectionRepository(super.collection);

  final Map<String, Map<String, dynamic>> records = {};
  int _seq = 0;
  bool ensured = false;
  bool failNextPut = false;

  @override
  Future<void> ensureCollection() async {
    ensured = true;
  }

  @override
  Future<List<({String id, Map<String, dynamic> data})>> getAll() async {
    return records.entries
        .map((e) => (id: e.key, data: Map<String, dynamic>.from(e.value)))
        .toList();
  }

  @override
  Future<String> put({String? id, required Map<String, dynamic> data}) async {
    if (failNextPut) {
      failNextPut = false;
      throw StateError('injected put failure');
    }
    final recordId = (id != null && id.isNotEmpty) ? id : 'rec_${++_seq}';
    records[recordId] = {...data, 'id': recordId};
    return recordId;
  }

  @override
  Future<void> putMany(
    List<({String id, Map<String, dynamic> data})> batch,
  ) async {
    final staged = <String, Map<String, dynamic>>{};
    for (final record in batch) {
      staged[record.id] = {...record.data, 'id': record.id};
    }
    records.addAll(staged);
  }

  @override
  Future<void> remove(String id) async {
    records.remove(id);
  }

  @override
  Future<void> removeAll() async {
    records.clear();
  }
}

class _FakePreferencesRepository extends PreferencesRepository {
  final Map<String, String> values = {};

  @override
  Future<String?> get(Preference preference) async => values[preference.key];

  @override
  Future<void> set(Preference preference, String value) async {
    values[preference.key] = value;
  }

  @override
  Future<StoreProfile> loadStoreProfile() async {
    final raw = await get(Preference.storeProfile);
    if (raw != null) {
      return StoreProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    }
    const defaults = StoreProfile();
    await saveStoreProfile(defaults);
    return defaults;
  }
}

void main() {
  group('LocalWatcher', () {
    test('notifies and awaits matching collection listeners only', () async {
      final watcher = LocalWatcher();
      var productsCalls = 0;
      var customersCalls = 0;
      var asyncCompleted = false;

      final unsubProducts = watcher.onCollection(Collection.products, () async {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        productsCalls++;
        asyncCompleted = true;
      });
      watcher.onCollection(Collection.customers, () {
        customersCalls++;
      });

      final streamEvents = <void>[];
      final sub = watcher.watchCollection(Collection.products).listen((_) {
        streamEvents.add(null);
      });

      await watcher.notifyCollection(Collection.products);
      expect(asyncCompleted, isTrue);
      expect(productsCalls, 1);
      expect(customersCalls, 0);
      expect(streamEvents.length, 1);

      unsubProducts();
      await watcher.notifyCollection(Collection.products);
      expect(productsCalls, 1);

      await sub.cancel();
      watcher.dispose();
    });

    test('notifyCollections deduplicates collections', () async {
      final watcher = LocalWatcher();
      var calls = 0;
      watcher.onCollection(Collection.orders, () => calls++);

      await watcher.notifyCollections([
        Collection.orders,
        Collection.orders,
        Collection.products,
      ]);
      expect(calls, 1);
      watcher.dispose();
    });

    test('notifies preference listeners and stops after dispose', () async {
      final watcher = LocalWatcher();
      var prefCalls = 0;
      watcher.onPreference(Preference.storeProfile, () => prefCalls++);

      await watcher.notifyPreference(Preference.storeProfile);
      expect(prefCalls, 1);

      watcher.dispose();
      await watcher.notifyPreference(Preference.storeProfile);
      expect(prefCalls, 1);
    });
  });

  group('StoreController local watching', () {
    late _FakeCollectionRepository productsRepo;
    late _FakeCollectionRepository customersRepo;
    late _FakeCollectionRepository ordersRepo;
    late _FakeCollectionRepository bulksRepo;
    late _FakeCollectionRepository paymentsRepo;
    late _FakePreferencesRepository prefsRepo;
    late StoreController controller;

    setUp(() {
      productsRepo = _FakeCollectionRepository(Collection.products);
      customersRepo = _FakeCollectionRepository(Collection.customers);
      ordersRepo = _FakeCollectionRepository(Collection.orders);
      bulksRepo = _FakeCollectionRepository(Collection.bulks);
      paymentsRepo = _FakeCollectionRepository(Collection.payments);
      prefsRepo = _FakePreferencesRepository();
      controller = StoreController(
        productsRepository: productsRepo,
        customersRepository: customersRepo,
        ordersRepository: ordersRepo,
        bulksRepository: bulksRepo,
        paymentsRepository: paymentsRepo,
        preferencesRepository: prefsRepo,
      );
    });

    tearDown(() {
      controller.dispose();
    });

    test('init ensures collections and loads initial state', () async {
      await productsRepo.put(
        id: 'p1',
        data: const Product(name: 'Widget', price: 12, stock: 5).toJson(),
      );

      await controller.init();

      expect(productsRepo.ensured, isTrue);
      expect(customersRepo.ensured, isTrue);
      expect(ordersRepo.ensured, isTrue);
      expect(bulksRepo.ensured, isTrue);
      expect(paymentsRepo.ensured, isTrue);
      expect(controller.initialized.value, isTrue);
      expect(controller.products.value.map((p) => p.id), ['p1']);
    });

    test(
      'product, customer, sale, and payment mutations update signals',
      () async {
        await controller.init();

        await controller.saveProduct(
          const Product(name: 'Cable', price: 100, stock: 10),
        );
        expect(controller.products.value.length, 1);
        final product = controller.products.value.first;

        final reg = await controller.registerClientQuick(name: 'Ali');
        expect(reg.error, isNull);
        expect(controller.customers.value.length, 1);
        final customerId = reg.customerId!;

        final saleErr = await controller.createSale(
          saleType: SaleType.customer,
          customerId: customerId,
          lines: [SaleLineRequest(product.id, 3)],
        );
        expect(saleErr, isNull);

        expect(controller.orders.value.length, 1);
        expect(controller.products.value.first.stock, 7);
        expect(controller.customerBalanceDue(customerId), 300);

        final payErr = await controller.recordCustomerPayment(
          customerId: customerId,
          amount: 120,
        );
        expect(payErr, isNull);

        expect(controller.payments.value.length, 1);
        expect(controller.customerBalanceDue(customerId), 180);

        await controller.deletePayment(controller.payments.value.first);
        expect(controller.payments.value, isEmpty);

        await controller.deleteOrder(controller.orders.value.first);
        expect(controller.orders.value, isEmpty);

        await controller.deleteProduct(controller.products.value.first);
        expect(controller.products.value, isEmpty);

        await controller.deleteCustomer(controller.customers.value.first);
        expect(controller.customers.value, isEmpty);
      },
    );

    test('bulk lifecycle and clearSelectedData update signals', () async {
      await controller.init();

      await controller.placeBulkOrder(
        title: 'Lot A',
        supplierNote: 'Supplier',
        bulkPrice: 200,
        deliveryCharge: 40,
        lines: const [
          BulkLineItem(description: 'Charger', sku: 'CHG-1', expectedCount: 10),
        ],
      );
      expect(controller.bulks.value.length, 1);
      final bulk = controller.bulks.value.first;

      await controller.receiveBulk(
        bulk.id,
        const [
          BulkLineItem(
            description: 'Charger',
            sku: 'CHG-1',
            expectedCount: 10,
            actualCount: 12,
            listingPrice: 50,
          ),
        ],
        '2 extra',
      );
      expect(controller.bulks.value.first.status, BulkStatus.received);

      final listing = await controller.listBulkToInventory(
        bulk.id,
        controller.bulks.value.first.lines,
      );
      expect(listing.error, isNull);
      expect(controller.bulks.value.first.status, BulkStatus.listed);
      expect(controller.products.value.length, 1);
      expect(controller.products.value.first.stock, 12);
      expect(controller.products.value.first.unitCost, 20);

      await controller.clearSelectedData(products: true);
      expect(controller.products.value, isEmpty);
      expect(controller.bulks.value.length, 1);
    });

    test('serializes sales so concurrent requests cannot oversell', () async {
      await productsRepo.put(
        id: 'limited',
        data: const Product(name: 'Limited', price: 10, stock: 5).toJson(),
      );
      await controller.init();

      final results = await Future.wait([
        controller.createSale(
          saleType: SaleType.cash,
          lines: const [SaleLineRequest('limited', 4)],
        ),
        controller.createSale(
          saleType: SaleType.cash,
          lines: const [SaleLineRequest('limited', 4)],
        ),
      ]);

      expect(results.where((result) => result == null).length, 1);
      expect(controller.products.value.single.stock, 1);
      expect(controller.orders.value.length, 1);
    });

    test('failed order write restores stock and reports failure', () async {
      await productsRepo.put(
        id: 'p1',
        data: const Product(name: 'Widget', price: 10, stock: 5).toJson(),
      );
      await controller.init();
      ordersRepo.failNextPut = true;

      final result = await controller.createSale(
        saleType: SaleType.cash,
        lines: const [SaleLineRequest('p1', 2)],
      );

      expect(result, contains('Could not save sale'));
      expect(controller.products.value.single.stock, 5);
      expect(controller.orders.value, isEmpty);
    });

    test('bulk listing retry does not add stock twice', () async {
      await controller.init();
      await controller.placeBulkOrder(
        title: 'Retry lot',
        supplierNote: '',
        bulkPrice: 100,
        deliveryCharge: 0,
        lines: const [
          BulkLineItem(description: 'Adapter', expectedCount: 2),
        ],
      );
      final bulk = controller.bulks.value.single;
      await controller.receiveBulk(
        bulk.id,
        const [
          BulkLineItem(
            description: 'Adapter',
            expectedCount: 2,
            actualCount: 2,
            listingPrice: 80,
          ),
        ],
        '',
      );
      bulksRepo.failNextPut = true;

      final firstAttempt = await controller.listBulkToInventory(
        bulk.id,
        controller.bulks.value.single.lines,
      );
      expect(firstAttempt.error, contains('Retry listing'));
      expect(productsRepo.records.length, 1);

      final retry = await controller.listBulkToInventory(
        bulk.id,
        controller.bulks.value.single.lines,
      );
      expect(retry.error, isNull);
      expect(productsRepo.records.length, 1);
      expect(controller.products.value.single.stock, 2);
    });

    test('dispose stops local watching', () async {
      await controller.init();
      controller.dispose();

      await productsRepo.put(
        id: 'p_after',
        data: const Product(name: 'After').toJson(),
      );
      await controller.watcher.notifyCollection(Collection.products);
      expect(controller.products.value, isEmpty);
    });
  });
}
