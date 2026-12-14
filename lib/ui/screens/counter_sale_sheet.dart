import 'package:ideal_store/ui/ideal_ui.dart';
import 'package:ideal_store/utils/core.dart';
import 'package:ideal_store/utils/store_currency.dart';

import '../../business/counter_sale_controller.dart';
import '../../business/store_controller.dart';
import '../../data/models.dart';
import '../../navigation/app_router.dart';
import '../components/empty_state.dart';
import '../components/frosted_search_field.dart';
import '../components/store_sheet.dart';
import '../components/store_snackbar.dart';
import '../glass/glass_ui.dart';

class CounterSaleSheet extends StatefulWidget {
  const CounterSaleSheet({
    required this.onDismiss,
    super.key,
  });

  final VoidCallback onDismiss;

  @override
  State<CounterSaleSheet> createState() => _CounterSaleSheetState();
}

class _CounterSaleSheetState extends State<CounterSaleSheet> {
  final _sku = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _sku.dispose();
    super.dispose();
  }

  double _cartTotal(
    StoreController store,
    List<CounterSaleLine> cartLines,
  ) {
    var total = 0.0;
    for (final line in cartLines) {
      final product = store.productById(line.productId);
      if (product == null) continue;
      final unit = line.unitPrice ?? product.price;
      total += unit * line.quantity;
    }
    return total;
  }

  Future<void> _completeSale(
    BuildContext context,
    StoreController store,
    CounterSaleController cart,
    SaleType saleType,
  ) async {
    if (_submitting) return;
    if (saleType == SaleType.customer && cart.customerId.value == null) {
      showStoreSnack(
        context,
        'Choose a customer for account sale',
        isError: true,
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final total = _cartTotal(store, cart.lines.value);
      final err = await store.createSale(
        saleType: saleType,
        lines: cart.toSaleRequests(),
        customerId: saleType == SaleType.customer
            ? cart.customerId.value
            : null,
      );
      if (!mounted) return;
      if (err != null) {
        showStoreSnack(context, err, isError: true);
        return;
      }
      widget.onDismiss();
      store.selectDeskPage(0);
      if (context.mounted) {
        showStoreSnack(
          context,
          'Sale complete — ${storeMoney.format(total)}',
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _addBySku(StoreController store, CounterSaleController cart) {
    final key = _sku.text.trim();
    if (key.isEmpty) return;
    final product = store.productBySku(key) ?? store.productById(key);
    if (product == null) {
      showStoreSnack(context, 'No product for “$key”', isError: true);
      return;
    }
    cart.addOrIncrementLine(product.id);
    _sku.clear();
    setState(() {});
  }

  Future<void> _editLinePrice(
    BuildContext context,
    StoreController store,
    CounterSaleController cart,
    int index,
  ) async {
    final line = cart.lines.value[index];
    final product = store.productById(line.productId);
    if (product == null) return;
    final current = line.unitPrice ?? product.price;
    final price = TextEditingController(text: current.toStringAsFixed(2));

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Price · ${product.name}'),
        content: TextField(
          controller: price,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Unit price',
            prefixText: storeCurrencyPrefix,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    if (ok == true) {
      final parsed = double.tryParse(price.text.trim());
      cart.setLineUnitPrice(index, parsed ?? product.price);
    }
    price.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = storeController();
    final cart = counterSaleController();

    return SignalConsumer.builder(
      builder: (context) {
        final cartLines = cart.lines.value;
        final saleType = cart.saleType.value;
        final total = _cartTotal(store, cartLines);
        final units = cart.totalUnits;
        final bottom = MediaQuery.viewInsetsOf(context).bottom;
        final customers = store.customers.value;

        return Padding(
          padding: EdgeInsets.only(bottom: bottom),
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.85,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 8, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Counter sale',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            Text(
                              cart.isEmpty
                                  ? 'Scan SKU or add products'
                                  : '$units items · ${storeMoney.format(total)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      if (!cart.isEmpty)
                        TextButton(
                          onPressed: cart.clearLines,
                          child: const Text('Clear'),
                        ),
                      IconButton(
                        onPressed: widget.onDismiss,
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _sku,
                          textInputAction: TextInputAction.search,
                          decoration: const InputDecoration(
                            hintText: 'SKU / scan',
                            prefixIcon: Icon(Icons.qr_code_scanner),
                            isDense: true,
                          ),
                          onSubmitted: (_) => _addBySku(store, cart),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.tonal(
                        onPressed: () => _addBySku(store, cart),
                        child: const Text('Add'),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: SegmentedButton<SaleType>(
                    segments: const [
                      ButtonSegment(
                        value: SaleType.cash,
                        icon: Icon(Icons.payments_outlined),
                        label: Text('Cash'),
                      ),
                      ButtonSegment(
                        value: SaleType.customer,
                        icon: Icon(Icons.person_outline),
                        label: Text('Account'),
                      ),
                    ],
                    selected: {saleType},
                    onSelectionChanged: (s) => cart.setSaleType(s.first),
                  ),
                ),
                if (saleType == SaleType.customer)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            decoration: const InputDecoration(
                              labelText: 'Customer',
                              isDense: true,
                            ),
                            initialValue:
                                customers.any(
                                  (c) => c.id == cart.customerId.value,
                                )
                                ? cart.customerId.value
                                : null,
                            items: [
                              for (final c in customers)
                                DropdownMenuItem(
                                  value: c.id,
                                  child: Text(c.name),
                                ),
                            ],
                            onChanged: cart.setCustomerId,
                          ),
                        ),
                        IconButton(
                          tooltip: 'New customer',
                          onPressed: () =>
                              storeRouter().push(const AddCustomerRoute()),
                          icon: const Icon(Icons.person_add_alt),
                        ),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => _pickProduct(context, store, cart),
                      icon: const Icon(Icons.add),
                      label: const Text('Browse stock'),
                    ),
                  ),
                ),
                Expanded(
                  child: cart.isEmpty
                      ? EmptyState(
                          icon: Icons.point_of_sale,
                          title: 'Ready to sell',
                          message: 'Enter a SKU above or browse stock to build the cart.',
                          actionLabel: 'Browse stock',
                          onAction: () => _pickProduct(context, store, cart),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          itemCount: cartLines.length,
                          itemBuilder: (context, i) {
                            final line = cartLines[i];
                            final product = store.productById(line.productId);
                            if (product == null) return const SizedBox.shrink();
                            final unit = line.unitPrice ?? product.price;
                            final overStock = line.quantity > product.stock;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: GlassPanel(
                                child: Column(
                                  children: [
                                    Row(
                                      children: [
                                        ProductGlyph(
                                          name: product.name,
                                          lowStock: product.stock <= 5,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                product.name,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .titleSmall,
                                              ),
                                              InkWell(
                                                onTap: () => _editLinePrice(
                                                  context,
                                                  store,
                                                  cart,
                                                  i,
                                                ),
                                                child: Text(
                                                  '${storeMoney.format(unit)} each · tap to edit',
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .bodySmall,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.close),
                                          onPressed: () => cart.removeLine(i),
                                        ),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        if (overStock) ...[
                                          StatusChip(
                                            label: 'Only ${product.stock} left',
                                          ),
                                          const SizedBox(width: 8),
                                        ],
                                        const Spacer(),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.remove_circle_outline,
                                          ),
                                          onPressed: () =>
                                              cart.decrementLine(i),
                                        ),
                                        Text(
                                          '${line.quantity}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.add_circle_outline,
                                          ),
                                          onPressed: () =>
                                              cart.incrementLine(i),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          storeMoney.format(
                                            unit * line.quantity,
                                          ),
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      GlassPanel(
                        child: Row(
                          children: [
                            Text(
                              'Total',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const Spacer(),
                            Text(
                              storeMoney.format(total),
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: cart.isEmpty || _submitting
                            ? null
                            : () => _completeSale(
                                context,
                                store,
                                cart,
                                saleType,
                              ),
                        icon: _submitting
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.check_circle_outline),
                        label: Text(
                          _submitting
                              ? 'Saving sale…'
                              : saleType == SaleType.cash
                              ? 'Complete cash sale'
                              : 'Charge account',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickProduct(
    BuildContext context,
    StoreController store,
    CounterSaleController cart,
  ) async {
    final search = TextEditingController();
    var query = '';

    final id = await showStoreSheet<String>(
      context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSt) {
            final q = query.trim().toLowerCase();
            final items = store.products.value.where((p) {
              if (p.stock <= 0) return false;
              if (q.isEmpty) return true;
              return p.name.toLowerCase().contains(q) ||
                  p.sku.toLowerCase().contains(q) ||
                  p.brand.toLowerCase().contains(q);
            }).toList();

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Add to sale', style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 12),
                FrostedSearchField(
                  hint: 'Search stock…',
                  controller: search,
                  onChanged: (v) => setSt(() => query = v),
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(ctx).height * 0.45,
                  ),
                  child: items.isEmpty
                      ? const Text('No in-stock products match.')
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: items.length,
                          itemBuilder: (ctx, i) {
                            final p = items[i];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: GlassPillTile(
                                leading: ProductGlyph(name: p.name),
                                title: p.name,
                                subtitle:
                                    '${p.sku} · ${storeMoney.format(p.price)} · ${p.stock} left',
                                onTap: () => Navigator.pop(ctx, p.id),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        );
      },
    );
    search.dispose();
    if (id != null) {
      cart.addOrIncrementLine(id);
    }
  }
}
