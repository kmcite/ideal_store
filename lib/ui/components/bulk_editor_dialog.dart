import 'package:flutter/services.dart';
import 'package:ideal_store/business/store_controller.dart';
import 'package:ideal_store/ui/ideal_ui.dart';

import '../../data/models.dart';
import '../../utils/store_currency.dart';
import '../glass/glass_ui.dart';
import 'section_header.dart';
import 'store_snackbar.dart';

Future<void> showPlaceBulkDialog(
  BuildContext context,
  StoreController cubit,
) async {
  final result = await showDialog<_BulkEditorResult>(
    context: context,
    builder: (context) => const BulkEditorDialog(),
  );
  if (result == null || !context.mounted) return;

  await cubit.placeBulkOrder(
    title: result.title,
    supplierNote: result.supplierNote,
    bulkPrice: result.bulkPrice,
    deliveryCharge: result.deliveryCharge,
    lines: result.toLineItems(),
  );
  if (context.mounted) {
    showStoreSnack(context, 'Bulk order placed');
  }
}

Future<void> showEditBulkDialog(
  BuildContext context,
  StoreController cubit,
  BulkPurchase bulk,
) async {
  if (bulk.status == BulkStatus.listed) {
    showStoreSnack(context, 'Listed bulks are read-only', isError: true);
    return;
  }

  final result = await showDialog<_BulkEditorResult>(
    context: context,
    builder: (context) => BulkEditorDialog(existing: bulk),
  );
  if (result == null || !context.mounted) return;

  await cubit.updateBulk(
    bulk.copyWith(
      title: result.title,
      supplierNote: result.supplierNote,
      bulkPrice: result.bulkPrice,
      deliveryCharge: result.deliveryCharge,
      lines: result.toLineItems(preserveFrom: bulk.lines),
    ),
  );
  if (context.mounted) {
    showStoreSnack(context, 'Bulk updated');
  }
}

class _BulkEditorResult {
  _BulkEditorResult({
    required this.title,
    required this.supplierNote,
    required this.bulkPrice,
    required this.deliveryCharge,
    required this.lines,
  });

  final String title;
  final String supplierNote;
  final double bulkPrice;
  final double deliveryCharge;
  final List<_LineDraft> lines;

  List<BulkLineItem> toLineItems({List<BulkLineItem>? preserveFrom}) {
    return [
      for (var i = 0; i < lines.length; i++)
        lines[i].toLineItem(
          preserve: preserveFrom != null && i < preserveFrom.length
              ? preserveFrom[i]
              : null,
        ),
    ];
  }
}

class _LineDraft {
  _LineDraft.empty({BulkStatus status = BulkStatus.ordered})
      : showReceiveFields = status == BulkStatus.received {
    description = TextEditingController();
    sku = TextEditingController();
    expected = TextEditingController(text: '1');
    if (showReceiveFields) {
      actual = TextEditingController(text: '1');
      listingPrice = TextEditingController();
    }
  }

  _LineDraft.fromLine(BulkLineItem line, BulkStatus status)
      : showReceiveFields = status == BulkStatus.received {
    description = TextEditingController(text: line.description);
    sku = TextEditingController(text: line.sku);
    expected = TextEditingController(text: line.expectedCount.toString());
    if (showReceiveFields) {
      actual = TextEditingController(
        text: (line.actualCount ?? line.expectedCount).toString(),
      );
      listingPrice = TextEditingController(
        text: line.listingPrice?.toString() ?? '',
      );
    }
  }

  final bool showReceiveFields;
  late final TextEditingController description;
  late final TextEditingController sku;
  late final TextEditingController expected;
  TextEditingController? actual;
  TextEditingController? listingPrice;

  void dispose() {
    description.dispose();
    sku.dispose();
    expected.dispose();
    actual?.dispose();
    listingPrice?.dispose();
  }

  BulkLineItem toLineItem({BulkLineItem? preserve}) {
    return BulkLineItem(
      description: description.text.trim().isEmpty
          ? 'Item'
          : description.text.trim(),
      sku: sku.text.trim(),
      expectedCount: int.tryParse(expected.text.trim()) ?? 1,
      actualCount: actual != null
          ? int.tryParse(actual!.text.trim())
          : preserve?.actualCount,
      listingPrice: listingPrice != null && listingPrice!.text.isNotEmpty
          ? double.tryParse(listingPrice!.text.trim())
          : preserve?.listingPrice,
      surpriseNote: preserve?.surpriseNote ?? '',
      productId: preserve?.productId,
      allocatedUnitCost: preserve?.allocatedUnitCost,
    );
  }
}

class BulkEditorDialog extends StatefulWidget {
  const BulkEditorDialog({this.existing, super.key});

  final BulkPurchase? existing;

  bool get isEdit => existing != null;

  @override
  State<BulkEditorDialog> createState() => _BulkEditorDialogState();
}

class _BulkEditorDialogState extends State<BulkEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _note;
  late final TextEditingController _bulkPrice;
  late final TextEditingController _delivery;
  late final List<_LineDraft> _lines;

  BulkStatus get _status => widget.existing?.status ?? BulkStatus.ordered;

  bool get _locked => _status == BulkStatus.listed;

  @override
  void initState() {
    super.initState();
    final b = widget.existing;
    _title = TextEditingController(text: b?.title ?? '');
    _note = TextEditingController(text: b?.supplierNote ?? '');
    _bulkPrice = TextEditingController(text: '${b?.bulkPrice ?? 0}');
    _delivery = TextEditingController(text: '${b?.deliveryCharge ?? 0}');
    if (b != null && b.lines.isNotEmpty) {
      _lines = [
        for (final line in b.lines) _LineDraft.fromLine(line, b.status),
      ];
    } else {
      _lines = [_LineDraft.empty(status: _status)];
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    _bulkPrice.dispose();
    _delivery.dispose();
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  void _addLine() {
    setState(() => _lines.add(_LineDraft.empty(status: _status)));
  }

  void _removeLine(int index) {
    if (_lines.length <= 1) return;
    setState(() {
      _lines[index].dispose();
      _lines.removeAt(index);
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.pop(
      context,
      _BulkEditorResult(
        title: _title.text.trim().isEmpty
            ? 'Bulk shipment'
            : _title.text.trim(),
        supplierNote: _note.text.trim(),
        bulkPrice: double.tryParse(_bulkPrice.text.trim()) ?? 0,
        deliveryCharge: double.tryParse(_delivery.text.trim()) ?? 0,
        lines: List<_LineDraft>.from(_lines),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 520,
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 8, 12),
              child: Row(
                children: [
                  const Icon(Icons.local_shipping_outlined, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.isEdit ? 'Edit bulk' : 'Place bulk order',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            if (widget.isEdit) ...[
              Padding(
                padding: const EdgeInsets.only(left: 20, bottom: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: StatusChip(label: _status.name.toUpperCase()),
                ),
              ),
            ],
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
                      const SectionHeader(
                        title: 'Shipment',
                        subtitle: 'Supplier and costs',
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _title,
                        decoration: const InputDecoration(
                          labelText: 'Title',
                          prefixIcon: Icon(Icons.label_outline),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _note,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Supplier note',
                          prefixIcon: Icon(Icons.sticky_note_2_outlined),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _bulkPrice,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'^\d*\.?\d{0,2}'),
                                ),
                              ],
                              decoration: const InputDecoration(
                                labelText: 'Bulk price',
                                prefixText: storeCurrencyPrefix,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _delivery,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'^\d*\.?\d{0,2}'),
                                ),
                              ],
                              decoration: const InputDecoration(
                                labelText: 'Delivery',
                                prefixText: storeCurrencyPrefix,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: SectionHeader(
                              title: 'Line items',
                              subtitle: _status == BulkStatus.received
                                  ? 'Received qty and list prices'
                                  : 'Add or remove products',
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _addLine,
                            icon: const Icon(Icons.add),
                            label: const Text('Add line'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      for (var i = 0; i < _lines.length; i++)
                        _LineCard(
                          index: i,
                          draft: _lines[i],
                          status: _status,
                          onRemove:
                              _lines.length > 1 ? () => _removeLine(i) : null,
                        ),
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
                    onPressed: _locked ? null : _submit,
                    icon: const Icon(Icons.check),
                    label: Text(widget.isEdit ? 'Save changes' : 'Place order'),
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

class _LineCard extends StatelessWidget {
  const _LineCard({
    required this.index,
    required this.draft,
    required this.status,
    this.onRemove,
  });

  final int index;
  final _LineDraft draft;
  final BulkStatus status;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    'Line ${index + 1}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const Spacer(),
                  if (onRemove != null)
                    IconButton(
                      tooltip: 'Remove line',
                      onPressed: onRemove,
                      icon: const Icon(Icons.delete_outline),
                    ),
                ],
              ),
              TextFormField(
                controller: draft.description,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  isDense: true,
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: draft.sku,
                decoration: const InputDecoration(
                  labelText: 'SKU',
                  hintText: 'Optional',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: draft.expected,
                enabled: status == BulkStatus.ordered,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Expected qty',
                  suffixText: 'units',
                  isDense: true,
                ),
                validator: (v) {
                  final n = int.tryParse(v?.trim() ?? '');
                  if (n == null || n < 1) return 'Min 1';
                  return null;
                },
              ),
              if (draft.actual != null) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: draft.actual,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Received qty',
                    suffixText: 'units',
                    isDense: true,
                  ),
                ),
              ],
              if (draft.listingPrice != null) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: draft.listingPrice,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'List price',
                    prefixText: storeCurrencyPrefix,
                    isDense: true,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}