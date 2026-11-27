import 'package:ideal_store/business/store_controller.dart';
import 'package:ideal_store/ui/ideal_ui.dart';
import 'package:ideal_store/ui/components/store_snackbar.dart';
import 'package:ideal_store/ui/glass/glass_ui.dart';
import 'package:ideal_store/utils/store_currency.dart';

import 'package:flutter/services.dart';

import 'section_header.dart';

/// Opens the add-product flow; saves via [cubit] when the user confirms.
Future<void> showAddProductDialog(
  BuildContext context,
  StoreController cubit,
) async {
  final draft = await showDialog<_ProductDraft>(
    context: context,
    barrierDismissible: true,
    builder: (context) => const _AddProductDialog(),
  );
  if (draft == null || !context.mounted) return;

  await cubit.addProductDraft(
    name: draft.name,
    brand: draft.brand,
    model: draft.model,
    sku: draft.sku,
    price: draft.price,
    stock: draft.stock,
  );
  if (context.mounted) {
    showStoreSnack(context, '${draft.name} added to inventory');
  }
}

class _ProductDraft {
  const _ProductDraft({
    required this.name,
    required this.brand,
    required this.model,
    required this.sku,
    required this.price,
    required this.stock,
  });

  final String name;
  final String brand;
  final String model;
  final String sku;
  final double price;
  final int stock;
}

class _AddProductDialog extends StatefulWidget {
  const _AddProductDialog();

  @override
  State<_AddProductDialog> createState() => _AddProductDialogState();
}

class _AddProductDialogState extends State<_AddProductDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _brand = TextEditingController();
  final _model = TextEditingController();
  final _sku = TextEditingController();
  final _price = TextEditingController(text: '50');
  final _stock = TextEditingController(text: '1');

  final _nameFocus = FocusNode();
  final _brandFocus = FocusNode();
  final _modelFocus = FocusNode();
  final _skuFocus = FocusNode();
  final _priceFocus = FocusNode();
  final _stockFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _name.addListener(_onFieldsChanged);
    _price.addListener(_onFieldsChanged);
    _stock.addListener(_onFieldsChanged);
  }

  void _onFieldsChanged() => setState(() {});

  @override
  void dispose() {
    _name.dispose();
    _brand.dispose();
    _model.dispose();
    _sku.dispose();
    _price.dispose();
    _stock.dispose();
    _nameFocus.dispose();
    _brandFocus.dispose();
    _modelFocus.dispose();
    _skuFocus.dispose();
    _priceFocus.dispose();
    _stockFocus.dispose();
    super.dispose();
  }

  String get _previewName {
    final n = _name.text.trim();
    return n.isEmpty ? 'New item' : n;
  }

  double? get _parsedPrice => double.tryParse(_price.text.trim());

  int? get _parsedStock => int.tryParse(_stock.text.trim());

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final price = _parsedPrice ?? 0;
    final stock = _parsedStock ?? 0;
    final sku = _sku.text.trim().isEmpty
        ? _generatedSku(_name.text.trim())
        : _sku.text.trim();

    Navigator.pop(
      context,
      _ProductDraft(
        name: _name.text.trim(),
        brand: _brand.text.trim(),
        model: _model.text.trim(),
        sku: sku,
        price: price,
        stock: stock,
      ),
    );
  }

  static String _generatedSku(String name) {
    final slug = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final suffix = DateTime.now().millisecondsSinceEpoch % 100000;
    if (slug.isEmpty) return 'sku-$suffix';
    return '$slug-$suffix';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final price = _parsedPrice;
    final stock = _parsedStock;
    final worth = (price != null && stock != null) ? price * stock : null;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 480,
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 8, 12),
              child: Row(
                children: [
                  ProductGlyph(name: _previewName, lowStock: (stock ?? 0) <= 5),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Add product', style: theme.textTheme.titleLarge),
                        const SizedBox(height: 2),
                        Text(
                          _previewName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  16,
                  20,
                  8 + MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SectionHeader(title: 'Identity'),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _name,
                        focusNode: _nameFocus,
                        textInputAction: TextInputAction.next,
                        textCapitalization: TextCapitalization.words,
                        autofocus: true,
                        onFieldSubmitted: (_) =>
                            FocusScope.of(context).requestFocus(_brandFocus),
                        decoration: const InputDecoration(
                          labelText: 'Name',
                          hintText: 'e.g. Cotton T-shirt',
                          prefixIcon: Icon(Icons.inventory_2_outlined),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Enter a product name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _brand,
                              focusNode: _brandFocus,
                              textInputAction: TextInputAction.next,
                              textCapitalization: TextCapitalization.words,
                              onFieldSubmitted: (_) => FocusScope.of(context)
                                  .requestFocus(_modelFocus),
                              decoration: const InputDecoration(
                                labelText: 'Brand',
                                prefixIcon: Icon(Icons.sell_outlined),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _model,
                              focusNode: _modelFocus,
                              textInputAction: TextInputAction.next,
                              onFieldSubmitted: (_) => FocusScope.of(
                                context,
                              ).requestFocus(_skuFocus),
                              decoration: const InputDecoration(
                                labelText: 'Model',
                                prefixIcon: Icon(Icons.style_outlined),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _sku,
                        focusNode: _skuFocus,
                        textInputAction: TextInputAction.next,
                        onFieldSubmitted: (_) =>
                            FocusScope.of(context).requestFocus(_priceFocus),
                        decoration: const InputDecoration(
                          labelText: 'SKU',
                          hintText: 'Optional — auto-generated if empty',
                          prefixIcon: Icon(Icons.qr_code_2_outlined),
                          helperText: 'Leave blank to generate a unique code on save',
                        ),
                      ),
                      const SizedBox(height: 20),
                      const SectionHeader(title: 'Pricing & stock'),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _price,
                              focusNode: _priceFocus,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'^\d*\.?\d{0,2}'),
                                ),
                              ],
                              textInputAction: TextInputAction.next,
                              onFieldSubmitted: (_) => FocusScope.of(
                                context,
                              ).requestFocus(_stockFocus),
                              decoration: const InputDecoration(
                                labelText: 'Unit price',
                                prefixText: storeCurrencyPrefix,
                              ),
                              validator: (v) {
                                final p = double.tryParse(v?.trim() ?? '');
                                if (p == null || p < 0) {
                                  return 'Enter a valid price';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _stock,
                              focusNode: _stockFocus,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _submit(),
                              decoration: const InputDecoration(
                                labelText: 'Stock',
                                suffixText: 'units',
                                prefixIcon: Icon(Icons.layers_outlined),
                              ),
                              validator: (v) {
                                final s = int.tryParse(v?.trim() ?? '');
                                if (s == null || s < 0) {
                                  return 'Enter stock count';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      if (worth != null && worth > 0) ...[
                        const SizedBox(height: 12),
                        GlassPanel(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.insights_outlined,
                                size: 20,
                                color: scheme.primary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Shelf value: ${worth.truncateToDouble() == worth ? storeMoneyWhole.format(worth) : storeMoney.format(worth)}',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.check),
                    label: const Text('Add to inventory'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}