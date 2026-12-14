import 'package:ideal_store/utils/core.dart';
import 'package:flutter/services.dart';
import 'package:ideal_store/business/store_controller.dart';
import 'package:ideal_store/data/models.dart';
import 'package:ideal_store/navigation/app_router.dart';
import 'package:ideal_store/ui/ideal_ui.dart';
import 'package:ideal_store/utils/store_currency.dart';

import '../components/not_found_panel.dart';
import '../components/section_header.dart';
import '../components/store_scaffold.dart';
import '../components/store_snackbar.dart';
import '../glass/glass_ui.dart';

class BulkEditorScreen extends StatefulWidget {
  const BulkEditorScreen({this.bulkId, super.key});

  /// Null when placing a new bulk order; non-null when editing an existing bulk.
  final String? bulkId;

  @override
  State<BulkEditorScreen> createState() => _BulkEditorScreenState();
}

class _BulkEditorScreenState extends State<BulkEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _note;
  late final TextEditingController _bulkPrice;
  late final TextEditingController _delivery;
  late final List<_LineDraft> _lines;

  BulkPurchase? _existing;
  bool _saving = false;

  BulkStatus get _status => _existing?.status ?? BulkStatus.ordered;

  bool get _locked => _status == BulkStatus.listed;

  @override
  void initState() {
    super.initState();
    _existing = widget.bulkId != null
        ? storeController().bulkById(widget.bulkId!)
        : null;
    final b = _existing;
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

  Future<void> _submit() async {
    if (_saving || _locked) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _saving = true);
    final cubit = storeController();
    final title = _title.text.trim().isEmpty
        ? 'Bulk shipment'
        : _title.text.trim();
    final supplierNote = _note.text.trim();
    final bulkPrice = double.tryParse(_bulkPrice.text.trim()) ?? 0;
    final deliveryCharge = double.tryParse(_delivery.text.trim()) ?? 0;

    final existing = _existing;
    if (existing == null) {
      await cubit.placeBulkOrder(
        title: title,
        supplierNote: supplierNote,
        bulkPrice: bulkPrice,
        deliveryCharge: deliveryCharge,
        lines: [for (final d in _lines) d.toLineItem()],
      );
      if (!mounted) return;
      showStoreSnack(context, 'Bulk order placed');
    } else {
      final items = [
        for (var i = 0; i < _lines.length; i++)
          _lines[i].toLineItem(
            preserve: i < existing.lines.length ? existing.lines[i] : null,
          ),
      ];
      await cubit.updateBulk(
        existing.copyWith(
          title: title,
          supplierNote: supplierNote,
          bulkPrice: bulkPrice,
          deliveryCharge: deliveryCharge,
          lines: items,
        ),
      );
      if (!mounted) return;
      showStoreSnack(context, 'Bulk updated');
    }
    storeRouter().pop();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.bulkId != null && _existing == null) {
      return StoreScaffold(
        title: 'Edit bulk',
        body: NotFoundPanel(
          title: 'Bulk shipment not found',
          onBack: () => storeRouter().pop(),
        ),
      );
    }

    final isEdit = _existing != null;

    return StoreScaffold(
      title: isEdit ? 'Edit bulk' : 'Place bulk order',
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            GlassPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: SectionHeader(
                          title: 'Shipment',
                          subtitle: 'Supplier and costs',
                        ),
                      ),
                      if (isEdit) StatusChip(label: _status.name.toUpperCase()),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _title,
                    enabled: !_locked,
                    decoration: const InputDecoration(
                      labelText: 'Title',
                      prefixIcon: Icon(Icons.label_outline),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _note,
                    enabled: !_locked,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Supplier note',
                      prefixIcon: Icon(Icons.sticky_note_2_outlined),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _bulkPrice,
                          enabled: !_locked,
                          keyboardType: const TextInputType.numberWithOptions(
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
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _delivery,
                          enabled: !_locked,
                          keyboardType: const TextInputType.numberWithOptions(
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
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: SectionHeader(
                    title: 'Line items (${_lines.length})',
                    subtitle: _status == BulkStatus.received
                        ? 'Received qty and list prices'
                        : 'Compact product lines',
                  ),
                ),
                if (!_locked)
                  FilledButton.tonalIcon(
                    onPressed: _addLine,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add line'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < _lines.length; i++)
              _CompactLineRow(
                index: i,
                draft: _lines[i],
                status: _status,
                locked: _locked,
                onRemove: !_locked && _lines.length > 1
                    ? () => _removeLine(i)
                    : null,
              ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _locked || _saving ? null : _submit,
              icon: const Icon(Icons.check),
              label: Text(isEdit ? 'Save changes' : 'Place order'),
            ),
          ],
        ),
      ),
    );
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

class _CompactLineRow extends SignalConsumer {
  const _CompactLineRow({
    required this.index,
    required this.draft,
    required this.status,
    required this.locked,
    this.onRemove,
  });

  final int index;
  final _LineDraft draft;
  final BulkStatus status;
  final bool locked;
  final VoidCallback? onRemove;

  static const _densePadding = EdgeInsets.symmetric(
    horizontal: 10,
    vertical: 8,
  );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
          child: Column(
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 24,
                    child: Text(
                      '${index + 1}.',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      controller: draft.description,
                      enabled: !locked,
                      decoration: const InputDecoration(
                        labelText: 'Item',
                        isDense: true,
                        contentPadding: _densePadding,
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: draft.sku,
                      enabled: !locked,
                      decoration: const InputDecoration(
                        labelText: 'SKU',
                        isDense: true,
                        contentPadding: _densePadding,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 68,
                    child: TextFormField(
                      controller: draft.expected,
                      enabled: !locked && status == BulkStatus.ordered,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Qty',
                        isDense: true,
                        contentPadding: _densePadding,
                      ),
                      validator: (v) {
                        final n = int.tryParse(v?.trim() ?? '');
                        if (n == null || n < 1) return 'Min 1';
                        return null;
                      },
                    ),
                  ),
                  if (onRemove != null)
                    IconButton(
                      tooltip: 'Remove line',
                      visualDensity: VisualDensity.compact,
                      onPressed: onRemove,
                      icon: const Icon(Icons.close, size: 18),
                    ),
                ],
              ),
              if (draft.actual != null || draft.listingPrice != null) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    const SizedBox(width: 24),
                    if (draft.actual != null)
                      Expanded(
                        child: TextFormField(
                          controller: draft.actual,
                          enabled: !locked,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Received',
                            isDense: true,
                            contentPadding: _densePadding,
                          ),
                        ),
                      ),
                    if (draft.actual != null && draft.listingPrice != null)
                      const SizedBox(width: 8),
                    if (draft.listingPrice != null)
                      Expanded(
                        child: TextFormField(
                          controller: draft.listingPrice,
                          enabled: !locked,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'List price',
                            prefixText: storeCurrencyPrefix,
                            isDense: true,
                            contentPadding: _densePadding,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
