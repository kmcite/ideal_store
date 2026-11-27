import 'dart:async';

import 'package:ideal_store/utils/core.dart';
import 'package:material_ui/material_ui.dart' show Brightness, ThemeMode;

import '../data/collection_repository.dart';
import '../utils/store_currency.dart';
import '../data/models.dart';
import '../data/preferences_repository.dart';
import '../ui/shop/shop_desk_page.dart';

/// App state controller — every field is a [Signal], so widgets subscribe
/// to exactly the slice they read.
class StoreController {
  StoreController({
    required this.productsRepository,
    required this.customersRepository,
    required this.ordersRepository,
    required this.bulksRepository,
    required this.paymentsRepository,
    required this.preferencesRepository,
  });

  // ── Collection state ────────────────────────────────────────────────

  final products = Signal<List<Product>>(const []);
  final customers = Signal<List<Customer>>(const []);
  final orders = Signal<List<StoreOrder>>(const []);
  final bulks = Signal<List<BulkPurchase>>(const []);
  final payments = Signal<List<CustomerPayment>>(const []);
  final storeProfile = Signal<StoreProfile>(const StoreProfile());

  // ── Desk UI state ───────────────────────────────────────────────────

  final productQuery = Signal<String>('');
  final productGrid = Signal<bool>(false);
  final customerQuery = Signal<String>('');
  final loading = Signal<bool>(false);
  final deskPageIndex = Signal<int>(0);
  final counterSaleOpen = Signal<bool>(false);
  final counterSaleSeedProductId = Signal<String?>(null);
  final initialized = Signal<bool>(false);

  // ── Derived values ──────────────────────────────────────────────────

  int get deskPageClamped =>
      deskPageIndex.value.clamp(0, ShopDeskPage.values.length - 1);

  List<Product> get filteredProducts {
    final q = productQuery.value.trim();
    final all = products.value;
    if (q.isEmpty) return all;
    final lower = q.toLowerCase();
    return all
        .where(
          (p) =>
              p.name.toLowerCase().contains(lower) ||
              p.model.toLowerCase().contains(lower) ||
              p.brand.toLowerCase().contains(lower) ||
              p.sku.toLowerCase().contains(lower),
        )
        .toList();
  }

  List<Customer> get filteredCustomers {
    final q = customerQuery.value.trim();
    final all = customers.value;
    if (q.isEmpty) return all;
    final lower = q.toLowerCase();
    return all
        .where(
          (c) =>
              c.name.toLowerCase().contains(lower) ||
              c.email.toLowerCase().contains(lower),
        )
        .toList();
  }

  String get inventoryWorth {
    final total = products.value.fold<double>(
      0,
      (s, p) => s + p.stock * p.price,
    );
    return _formatWorth(total);
  }

  // ── Infrastructure ──────────────────────────────────────────────────

  final CollectionRepository productsRepository;
  final CollectionRepository customersRepository;
  final CollectionRepository ordersRepository;
  final CollectionRepository bulksRepository;
  final CollectionRepository paymentsRepository;
  final PreferencesRepository preferencesRepository;

  final List<StreamSubscription<void>> _subs = [];

  Future<void> init() async {
    await Future.wait([
      productsRepository.ensureCollection(),
      customersRepository.ensureCollection(),
      ordersRepository.ensureCollection(),
      bulksRepository.ensureCollection(),
      paymentsRepository.ensureCollection(),
    ]);
    await refreshAll();

    _subs.addAll([
      productsRepository.watchChanges().listen((_) => refreshProducts()),
      customersRepository.watchChanges().listen((_) => refreshCustomers()),
      ordersRepository.watchChanges().listen((_) => refreshOrders()),
      bulksRepository.watchChanges().listen((_) => refreshBulks()),
      paymentsRepository.watchChanges().listen((_) => refreshPayments()),
      preferencesRepository
          .watchStoreProfile()
          .listen((_) => refreshStoreProfile()),
    ]);
    initialized.value = true;
  }

  void dispose() {
    for (final s in _subs) {
      unawaited(s.cancel());
    }
  }

  BulkPurchase? bulkById(String id) {
    for (final b in bulks.value) {
      if (b.id == id) return b;
    }
    return null;
  }

  Product? productById(String id) {
    for (final p in products.value) {
      if (p.id == id) return p;
    }
    return null;
  }

  Product? productBySku(String sku) {
    final key = sku.trim();
    if (key.isEmpty) return null;
    for (final p in products.value) {
      if (p.sku.toLowerCase() == key.toLowerCase()) return p;
    }
    return null;
  }

  Future<void> refreshAll() async {
    await Future.wait([
      refreshProducts(),
      refreshCustomers(),
      refreshOrders(),
      refreshBulks(),
      refreshPayments(),
      refreshStoreProfile(),
    ]);
  }

  Future<void> refreshProducts() async {
    final raw = await productsRepository.getAll();
    products.value = raw.map((r) => Product.fromRecord(r.id, r.data)).toList();
  }

  Future<void> refreshCustomers() async {
    final raw = await customersRepository.getAll();
    customers.value = raw
        .map((r) => Customer.fromRecord(r.id, r.data))
        .toList();
  }

  Future<void> refreshOrders() async {
    final raw = await ordersRepository.getAll();
    final list = raw.map((r) => StoreOrder.fromRecord(r.id, r.data)).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    orders.value = list;
  }

  Future<void> refreshBulks() async {
    final raw = await bulksRepository.getAll();
    final list = raw.map((r) => BulkPurchase.fromRecord(r.id, r.data)).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    bulks.value = list;
  }

  Future<void> refreshPayments() async {
    final raw = await paymentsRepository.getAll();
    final list =
        raw.map((r) => CustomerPayment.fromRecord(r.id, r.data)).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    payments.value = list;
  }

  Future<void> refreshStoreProfile() async {
    storeProfile.value = await preferencesRepository.loadStoreProfile();
  }

  Future<void> _saveStoreProfile(StoreProfile profile) async {
    storeProfile.value = profile;
    await preferencesRepository.saveStoreProfile(profile);
  }

  void selectDeskPage(int index) {
    deskPageIndex.value = index.clamp(
      0,
      ShopDeskPage.values.length - 1,
    );
  }

  void selectDeskPageEnum(ShopDeskPage page) => selectDeskPage(page.index);

  void openCounterSale({String? seedProductId}) {
    counterSaleSeedProductId.value = seedProductId;
    counterSaleOpen.value = true;
  }

  void closeCounterSale() {
    counterSaleOpen.value = false;
    counterSaleSeedProductId.value = null;
  }

  /// Wipes every Ideal Store collection and resets profile (keeps theme).
  Future<void> clearAllAppData() async {
    final theme = storeProfile.value.themeMode;
    loading.value = true;
    try {
      await clearSelectedData(
        products: true,
        customers: true,
        orders: true,
        bulks: true,
        payments: true,
        resetProfile: true,
        manageLoading: false,
      );
      productQuery.value = '';
      customerQuery.value = '';
      productGrid.value = false;
      deskPageIndex.value = 0;
      closeCounterSale();
      storeProfile.value = storeProfile.value.copyWith(themeMode: theme);
      await preferencesRepository.saveStoreProfile(
        storeProfile.value,
      );
    } finally {
      loading.value = false;
    }
  }

  void setThemeMode(ThemeMode mode) {
    _saveStoreProfile(storeProfile.value.copyWith(themeMode: mode));
  }

  bool get followsSystemTheme =>
      storeProfile.value.themeMode == ThemeMode.system;

  /// When [follow] is true, uses [ThemeMode.system]. When false, picks
  /// light or dark from [platformBrightness] if currently on system.
  void setFollowSystemTheme(bool follow, Brightness platformBrightness) {
    if (follow) {
      setThemeMode(ThemeMode.system);
      return;
    }
    final mode = storeProfile.value.themeMode;
    if (mode == ThemeMode.system) {
      setThemeMode(
        platformBrightness == Brightness.dark
            ? ThemeMode.dark
            : ThemeMode.light,
      );
    }
  }

  void setManualLightDark({required bool dark}) {
    setThemeMode(dark ? ThemeMode.dark : ThemeMode.light);
  }

  /// Clears chosen collections and/or resets store profile (not other apps).
  Future<void> clearSelectedData({
    bool products = false,
    bool customers = false,
    bool orders = false,
    bool bulks = false,
    bool payments = false,
    bool resetProfile = false,
    bool manageLoading = true,
  }) async {
    if (!products &&
        !customers &&
        !orders &&
        !bulks &&
        !payments &&
        !resetProfile) {
      return;
    }
    if (manageLoading) loading.value = true;
    try {
      final tasks = <Future<void>>[];
      if (products) tasks.add(productsRepository.removeAll());
      if (customers) tasks.add(customersRepository.removeAll());
      if (orders) tasks.add(ordersRepository.removeAll());
      if (bulks) tasks.add(bulksRepository.removeAll());
      if (payments) tasks.add(paymentsRepository.removeAll());
      await Future.wait(tasks);

      if (resetProfile) {
        final theme = storeProfile.value.themeMode;
        const defaults = StoreProfile();
        await preferencesRepository.saveStoreProfile(
          defaults.copyWith(themeMode: theme),
        );
        storeProfile.value = defaults.copyWith(themeMode: theme);
      }

      if (products) await refreshProducts();
      if (customers) await refreshCustomers();
      if (orders) await refreshOrders();
      if (bulks) await refreshBulks();
      if (payments) await refreshPayments();
    } finally {
      if (manageLoading) loading.value = false;
    }
  }

  void updateManagerName(String name) =>
      _saveStoreProfile(storeProfile.value.copyWith(managerName: name.trim()));

  void updateStoreName(String name) =>
      _saveStoreProfile(storeProfile.value.copyWith(storeName: name.trim()));

  void updateStoreCity(StoreCity city) =>
      _saveStoreProfile(storeProfile.value.copyWith(city: city));

  void setProductQuery(String query) => productQuery.value = query;

  void toggleProductGrid() => productGrid.value = !productGrid.value;

  void setCustomerQuery(String query) => customerQuery.value = query;

  Future<void> saveProduct(Product product) async {
    loading.value = true;
    try {
      await productsRepository.put(
        id: product.id.isNotEmpty ? product.id : null,
        data: product.toJson(),
      );
    } finally {
      loading.value = false;
    }
  }

  Future<void> addProductDraft({
    required String name,
    required String brand,
    required String model,
    required String sku,
    required double price,
    required int stock,
    double? unitCost,
  }) async {
    await saveProduct(
      Product(
        sku: sku.trim(),
        name: name.trim().isEmpty ? 'Product' : name.trim(),
        brand: brand.trim(),
        model: model.trim(),
        price: price,
        stock: stock,
        unitCost: unitCost,
      ),
    );
  }

  Future<void> deleteProduct(Product product) async {
    loading.value = true;
    try {
      await productsRepository.remove(product.id);
    } finally {
      loading.value = false;
    }
  }

  Future<void> saveCustomer(Customer customer) async {
    loading.value = true;
    try {
      await customersRepository.put(
        id: customer.id.isNotEmpty ? customer.id : null,
        data: customer.toJson(),
      );
    } finally {
      loading.value = false;
    }
  }

  Future<({String? customerId, String? error})> registerClientQuick({
    required String name,
    String email = '',
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return (customerId: null, error: 'Enter a client name');
    }
    loading.value = true;
    try {
      final existing = _firstOrNull(
        customers.value.where(
          (c) => c.name.toLowerCase() == trimmed.toLowerCase(),
        ),
      );
      if (existing != null) {
        return (customerId: existing.id, error: null);
      }
      final customer = Customer(name: trimmed, email: email.trim());
      final id = await customersRepository.put(data: customer.toJson());
      customers.value = [
        customer.copyWith(id: id),
        ...customers.value,
      ];
      return (customerId: id, error: null);
    } catch (e) {
      return (customerId: null, error: e.toString());
    } finally {
      loading.value = false;
    }
  }

  Future<void> deleteCustomer(Customer customer) async {
    await customersRepository.remove(customer.id);
  }

  Future<void> deleteOrder(StoreOrder order) async {
    await ordersRepository.remove(order.id);
  }

  String? recordCustomerPayment({
    required String customerId,
    required double amount,
    String note = '',
  }) {
    if (amount <= 0) return 'Enter an amount greater than zero';
    final customer = _firstOrNull(
      customers.value.where((c) => c.id == customerId),
    );
    if (customer == null) return 'Person not found';
    unawaited(_recordPayment(customer, amount, note));
    return null;
  }

  Future<void> _recordPayment(
    Customer customer,
    double amount,
    String note,
  ) async {
    loading.value = true;
    try {
      final payment = CustomerPayment(
        customerId: customer.id,
        customerName: customer.name,
        amount: amount,
        note: note.trim(),
        createdAt: DateTime.now().millisecondsSinceEpoch,
      );
      await paymentsRepository.put(data: payment.toJson());
    } finally {
      loading.value = false;
    }
  }

  Future<void> deletePayment(CustomerPayment payment) async {
    await paymentsRepository.remove(payment.id);
  }

  Future<void> saveBulk(BulkPurchase bulk) async {
    loading.value = true;
    try {
      await bulksRepository.put(
        id: bulk.id.isNotEmpty ? bulk.id : null,
        data: bulk.toJson(),
      );
    } finally {
      loading.value = false;
    }
  }

  Future<void> deleteBulk(BulkPurchase bulk) async {
    await bulksRepository.remove(bulk.id);
  }

  /// Updates a bulk that is not yet listed to inventory.
  Future<void> updateBulk(BulkPurchase bulk) async {
    if (bulk.status == BulkStatus.listed) return;
    final normalized = bulk.lines
        .where((l) => l.description.trim().isNotEmpty && l.expectedCount > 0)
        .toList();
    if (normalized.isEmpty) return;
    await saveBulk(bulk.copyWith(lines: normalized));
  }

  Future<void> placeBulkOrder({
    required String title,
    required String supplierNote,
    required double bulkPrice,
    required double deliveryCharge,
    required List<BulkLineItem> lines,
  }) async {
    final normalized = lines
        .where((l) => l.description.trim().isNotEmpty && l.expectedCount > 0)
        .toList();
    if (normalized.isEmpty) return;
    await saveBulk(
      BulkPurchase(
        title: title.trim().isEmpty ? 'Bulk shipment' : title.trim(),
        supplierNote: supplierNote.trim(),
        bulkPrice: bulkPrice,
        deliveryCharge: deliveryCharge,
        status: BulkStatus.ordered,
        lines: normalized,
        createdAt: DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> receiveBulk(
    String bulkId,
    List<BulkLineItem> lines,
    String surpriseNotes,
  ) async {
    final existing = bulkById(bulkId);
    if (existing == null || existing.status != BulkStatus.ordered) return;
    await saveBulk(
      existing.copyWith(
        status: BulkStatus.received,
        lines: lines,
        receivedSurpriseNotes: surpriseNotes.trim(),
        receivedAt: DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  double _blendedUnitCost(Product? existing, int addedQty, double incoming) {
    if (addedQty <= 0) return incoming;
    if (existing == null) return incoming;
    final oldStock = existing.stock;
    final oldCost = existing.unitCost ?? incoming;
    final totalStock = oldStock + addedQty;
    if (totalStock <= 0) return incoming;
    return (oldStock * oldCost + addedQty * incoming) / totalStock;
  }

  Future<void> listBulkToInventory(
    String bulkId,
    List<BulkLineItem> lines,
  ) async {
    final existing = bulkById(bulkId);
    if (existing == null || existing.status != BulkStatus.received) return;
    loading.value = true;
    try {
      final perUnit = existing.landedCostPerUnit(lines);
      final updatedLines = <BulkLineItem>[];
      for (final line in lines) {
        final stock = line.actualCount ?? 0;
        final price = line.listingPrice ?? 0;
        if (stock <= 0 || price <= 0) {
          updatedLines.add(
            line.copyWith(allocatedUnitCost: stock > 0 ? perUnit : null),
          );
          continue;
        }
        Product? existingProduct = line.productId != null
            ? productById(line.productId!)
            : null;
        existingProduct ??= productBySku(line.sku);
        final unitCost = _blendedUnitCost(existingProduct, stock, perUnit);
        final Product product;
        if (existingProduct != null) {
          product = existingProduct.copyWith(
            sku: existingProduct.sku.isEmpty
                ? line.sku.trim()
                : existingProduct.sku,
            stock: existingProduct.stock + stock,
            price: price,
            unitCost: unitCost,
          );
        } else {
          product = Product(
            sku: line.sku.trim(),
            name: line.description.trim(),
            model: 'Bulk',
            brand: existing.title,
            price: price,
            unitCost: unitCost,
            stock: stock,
          );
        }
        final savedId = await productsRepository.put(
          id: product.id.isNotEmpty ? product.id : null,
          data: product.toJson(),
        );
        updatedLines.add(
          line.copyWith(productId: savedId, allocatedUnitCost: perUnit),
        );
      }
      await bulksRepository.put(
        id: existing.id,
        data: existing
            .copyWith(
              status: BulkStatus.listed,
              lines: updatedLines,
              listedAt: DateTime.now().millisecondsSinceEpoch,
            )
            .toJson(),
      );
    } finally {
      loading.value = false;
    }
  }

  String? createSale({
    required SaleType saleType,
    required List<SaleLineRequest> lines,
    String? customerId,
  }) {
    if (lines.isEmpty) return 'Add at least one product';
    final customer = customerId != null
        ? _firstOrNull(customers.value.where((c) => c.id == customerId))
        : null;
    if (saleType == SaleType.customer && customer == null) {
      return 'Customer not found';
    }

    final merged = <String, SaleLineRequest>{};
    for (final line in lines) {
      final prev = merged[line.productId];
      if (prev == null) {
        merged[line.productId] = line;
      } else {
        merged[line.productId] = SaleLineRequest(
          line.productId,
          prev.quantity + line.quantity,
          unitPrice: prev.unitPrice ?? line.unitPrice,
        );
      }
    }

    final orderLines = <OrderLine>[];
    final stockUpdates = <String, Product>{};

    for (final req in merged.values) {
      if (req.quantity <= 0) {
        return 'Quantity must be at least 1 for each line';
      }
      final product = _firstOrNull(
        products.value.where((p) => p.id == req.productId),
      );
      if (product == null) return 'Product not found';
      final available = stockUpdates[product.id]?.stock ?? product.stock;
      if (available < req.quantity) {
        return 'Not enough ${product.name} (have $available)';
      }
      final linePrice = (req.unitPrice != null && req.unitPrice! >= 0)
          ? req.unitPrice!
          : product.price;
      orderLines.add(
        OrderLine(
          productId: product.id,
          productName: product.name,
          quantity: req.quantity,
          unitPrice: linePrice,
        ),
      );
      final base = stockUpdates[product.id] ?? product;
      stockUpdates[product.id] = base.copyWith(stock: available - req.quantity);
    }

    unawaited(_persistSale(saleType, customer, orderLines, stockUpdates));
    return null;
  }

  Future<void> _persistSale(
    SaleType saleType,
    Customer? customer,
    List<OrderLine> orderLines,
    Map<String, Product> stockUpdates,
  ) async {
    loading.value = true;
    try {
      final total = orderLines.fold<double>(
        0,
        (s, l) => s + l.quantity * l.unitPrice,
      );
      final order = StoreOrder(
        saleType: saleType,
        customerId: customer?.id,
        customerName: customer?.name,
        lines: orderLines,
        total: total,
        createdAt: DateTime.now().millisecondsSinceEpoch,
      );
      await ordersRepository.put(data: order.toJson());
      for (final product in stockUpdates.values) {
        await productsRepository.put(id: product.id, data: product.toJson());
      }
    } finally {
      loading.value = false;
    }
  }

  String? quickCashSale(String productId) => createSale(
    saleType: SaleType.cash,
    lines: [SaleLineRequest(productId, 1)],
  );

  List<StoreOrder> get todaysOrders {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
    return orders.value.where((o) => o.createdAt >= start).toList();
  }

  double get todaysSalesTotal =>
      todaysOrders.fold<double>(0, (s, o) => s + o.total);

  List<StoreOrder> customerAccountOrders(String customerId) {
    final list =
        orders.value
            .where((o) => o.isAccountSale && o.customerId == customerId)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  List<CustomerPayment> customerPayments(String customerId) {
    final list =
        payments.value.where((p) => p.customerId == customerId).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  double customerTotalCharged(String customerId) =>
      customerAccountOrders(customerId).fold<double>(0, (s, o) => s + o.total);

  double customerTotalReceived(String customerId) =>
      customerPayments(customerId).fold<double>(0, (s, p) => s + p.amount);

  double customerBalanceDue(String customerId) =>
      customerTotalCharged(customerId) - customerTotalReceived(customerId);

  T? _firstOrNull<T>(Iterable<T> it) {
    final iterator = it.iterator;
    if (!iterator.moveNext()) return null;
    return iterator.current;
  }

  static String _formatWorth(double temp) => formatStoreWorth(temp);
}

/// App state — one [StoreController] for the process (not a [Computed]: that
/// would recreate the instance, drop [init] subscriptions, and wipe signals).
final StoreController _storeController = StoreController(
  productsRepository: productsRepository,
  customersRepository: customersRepository,
  ordersRepository: ordersRepository,
  bulksRepository: bulksRepository,
  paymentsRepository: paymentsRepository,
  preferencesRepository: preferencesRepository,
);

StoreController storeController() => _storeController;
