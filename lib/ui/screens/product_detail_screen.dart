import 'package:flutter/services.dart';
import 'package:ideal_store/navigation/app_router.dart';
import 'package:ideal_store/ui/ideal_ui.dart';
import 'package:ideal_store/utils/core.dart';
import 'package:ideal_store/utils/store_currency.dart';

import '../../business/store_controller.dart';
import '../../data/models.dart';
import '../components/not_found_panel.dart';
import '../components/section_header.dart';
import '../components/store_scaffold.dart';
import '../components/store_snackbar.dart';
import '../glass/glass_ui.dart';

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({required this.productId, super.key});

  final String productId;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late final TextEditingController _name;
  late final TextEditingController _brand;
  late final TextEditingController _model;
  late final TextEditingController _sku;
  late final TextEditingController _price;
  late final TextEditingController _stock;
  late final TextEditingController _unitCost;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController();
    _brand = TextEditingController();
    _model = TextEditingController();
    _sku = TextEditingController();
    _price = TextEditingController();
    _stock = TextEditingController();
    _unitCost = TextEditingController();
  }

  @override
  void dispose() {
    for (final c in [_name, _brand, _model, _sku, _price, _stock, _unitCost]) {
      c.dispose();
    }
    super.dispose();
  }

  void _load(Product? product) {
    if (product == null) return;
    _name.text = product.name;
    _brand.text = product.brand;
    _model.text = product.model;
    _sku.text = product.sku;
    _price.text = product.price.toString();
    _stock.text = product.stock.toString();
    _unitCost.text = product.unitCost?.toString() ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final cubit = storeController();
    return SignalConsumer.builder(
      builder: (context) {
        final product = cubit.productById(widget.productId);
        if (product != null && _name.text.isEmpty) {
          _load(product);
        }

        if (product == null) {
          return StoreScaffold(
            title: 'Product',
            body: NotFoundPanel(
              title: 'Product not found',
              onBack: () => storeRouter().pop(),
            ),
          );
        }

        final low = product.stock <= 5;
        final stock = int.tryParse(_stock.text) ?? product.stock;
        final price = double.tryParse(_price.text) ?? product.price;

        return StoreScaffold(
          title: 'Edit product',
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  ProductGlyph(name: _name.text.trim().isEmpty ? product.name : _name.text, lowStock: stock <= 5),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          style: Theme.of(context).textTheme.titleLarge,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (low)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: StatusChip(label: 'Low stock'),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              GlassPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SectionHeader(title: 'Details'),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Name',
                        prefixIcon: Icon(Icons.label_outline),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _brand,
                            decoration: const InputDecoration(
                              labelText: 'Brand',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _model,
                            decoration: const InputDecoration(
                              labelText: 'Model',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _sku,
                      decoration: const InputDecoration(
                        labelText: 'SKU',
                        prefixIcon: Icon(Icons.qr_code_2_outlined),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              GlassPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SectionHeader(title: 'Inventory'),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _price,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'^\d*\.?\d{0,2}'),
                              ),
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Price',
                              prefixText: storeCurrencyPrefix,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _stock,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Stock',
                              suffixText: 'units',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _unitCost,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Unit cost',
                        hintText: 'Optional',
                        prefixText: storeCurrencyPrefix,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Shelf value: ${storeMoney.format(price * stock)}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () async {
                  await cubit.saveProduct(
                    product.copyWith(
                      name: _name.text.trim(),
                      brand: _brand.text.trim(),
                      model: _model.text.trim(),
                      sku: _sku.text.trim(),
                      price: double.tryParse(_price.text) ?? product.price,
                      stock: int.tryParse(_stock.text) ?? product.stock,
                      unitCost: double.tryParse(_unitCost.text),
                    ),
                  );
                  if (context.mounted) {
                    showStoreSnack(context, 'Product saved');
                    storeRouter().pop();
                  }
                },
                icon: const Icon(Icons.check),
                label: const Text('Save changes'),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Delete product?'),
                      content: Text('Remove “${product.name}” from inventory.'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) {
                    await cubit.deleteProduct(product);
                    if (context.mounted) storeRouter().pop();
                  }
                },
                icon: const Icon(Icons.delete_outline),
                label: const Text('Delete product'),
              ),
            ],
          ),
        );
      },
    );
  }
}