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

class ReceiveBulkScreen extends StatefulWidget {
  const ReceiveBulkScreen({required this.bulkId, super.key});

  final String bulkId;

  @override
  State<ReceiveBulkScreen> createState() => _ReceiveBulkScreenState();
}

class _ReceiveBulkScreenState extends State<ReceiveBulkScreen> {
  final _formKey = GlobalKey<FormState>();
  final _notes = TextEditingController();
  late final List<_ReceiveLineDraft> _lines;
  BulkPurchase? _bulk;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _bulk = storeController().bulkById(widget.bulkId);
    final bulk = _bulk;
    _notes.text = bulk?.receivedSurpriseNotes ?? '';
    _lines = bulk == null
        ? []
        : [for (final l in bulk.lines) _ReceiveLineDraft.fromLine(l)];
  }

  @override
  void dispose() {
    _notes.dispose();
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  void _addSurprise() {
    setState(() => _lines.add(_ReceiveLineDraft.surprise()));
  }

  void _removeSurprise(int index) {
    if (!_lines[index].isSurprise) return;
    setState(() {
      _lines[index].dispose();
      _lines.removeAt(index);
    });
  }

  Future<void> _submit() async {
    final bulk = _bulk;
    if (bulk == null || _saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _saving = true);
    final resultLines = [for (final d in _lines) d.toLineItem()];
    await storeController().receiveBulk(bulk.id, resultLines, _notes.text);
    if (!mounted) return;
    showStoreSnack(context, 'Marked as received');
    storeRouter().pop();
  }

  @override
  Widget build(BuildContext context) {
    final bulk = _bulk;
    if (bulk == null) {
      return StoreScaffold(
        title: 'Receive bulk',
        body: NotFoundPanel(
          title: 'Bulk shipment not found',
          onBack: () => storeRouter().pop(),
        ),
      );
    }

    return StoreScaffold(
      title: 'Receive shipment',
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            GlassPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionHeader(
                    title: bulk.title.isEmpty ? 'Bulk shipment' : bulk.title,
                    subtitle: 'Adjust actual quantities or add surprise items',
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _notes,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Receiving / surprise notes',
                      hintText: 'Optional notes about shortages, extras, or surprises',
                      prefixIcon: Icon(Icons.sticky_note_2_outlined),
                      isDense: true,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: SectionHeader(
                    title: 'Items (${_lines.length})',
                    subtitle: 'Set 0 if missing, or higher if extra arrived',
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: _addSurprise,
                  icon: const Icon(Icons.card_giftcard_outlined, size: 18),
                  label: const Text('Add surprise'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < _lines.length; i++)
              _ReceiveLineCard(
                index: i,
                draft: _lines[i],
                onRemove: _lines[i].isSurprise ? () => _removeSurprise(i) : null,
              ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _saving ? null : _submit,
              icon: const Icon(Icons.inventory),
              label: const Text('Confirm received'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReceiveLineDraft {
  _ReceiveLineDraft.fromLine(BulkLineItem line)
      : isSurprise = false,
        base = line,
        description = TextEditingController(text: line.description),
        sku = TextEditingController(text: line.sku),
        actual = TextEditingController(
          text: (line.actualCount ?? line.expectedCount).toString(),
        ),
        listingPrice = TextEditingController(
          text: line.listingPrice?.toString() ?? '',
        );

  _ReceiveLineDraft.surprise()
      : isSurprise = true,
        base = null,
        description = TextEditingController(),
        sku = TextEditingController(),
        actual = TextEditingController(text: '1'),
        listingPrice = TextEditingController();

  final bool isSurprise;
  final BulkLineItem? base;
  final TextEditingController description;
  final TextEditingController sku;
  final TextEditingController actual;
  final TextEditingController listingPrice;

  void dispose() {
    description.dispose();
    sku.dispose();
    actual.dispose();
    listingPrice.dispose();
  }

  BulkLineItem toLineItem() {
    final qty = int.tryParse(actual.text.trim()) ?? 0;
    final price = double.tryParse(listingPrice.text.trim());
    if (base != null) {
      return base!.copyWith(
        actualCount: qty,
        listingPrice: price ?? base!.listingPrice,
      );
    }
    return BulkLineItem(
      description: description.text.trim().isEmpty
          ? 'Surprise item'
          : description.text.trim(),
      sku: sku.text.trim(),
      expectedCount: 0,
      actualCount: qty,
      listingPrice: price,
      surpriseNote: 'Surprise item',
    );
  }
}

class _ReceiveLineCard extends SignalConsumer {
  const _ReceiveLineCard({
    required this.index,
    required this.draft,
    this.onRemove,
  });

  final int index;
  final _ReceiveLineDraft draft;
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
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: draft.isSurprise
                        ? TextFormField(
                            controller: draft.description,
                            decoration: const InputDecoration(
                              labelText: 'Surprise item',
                              isDense: true,
                              contentPadding: _densePadding,
                            ),
                            validator: (v) =>
                                v == null || v.trim().isEmpty ? 'Required' : null,
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                draft.base!.description,
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              Text(
                                'Expected ${draft.base!.expectedCount}'
                                '${draft.base!.sku.isNotEmpty ? " · ${draft.base!.sku}" : ""}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                  ),
                  if (onRemove != null)
                    IconButton(
                      tooltip: 'Remove surprise',
                      visualDensity: VisualDensity.compact,
                      onPressed: onRemove,
                      icon: const Icon(Icons.close, size: 18),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  if (draft.isSurprise) ...[
                    Expanded(
                      child: TextFormField(
                        controller: draft.sku,
                        decoration: const InputDecoration(
                          labelText: 'SKU (opt)',
                          isDense: true,
                          contentPadding: _densePadding,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: TextFormField(
                      controller: draft.actual,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Received qty',
                        isDense: true,
                        contentPadding: _densePadding,
                      ),
                      validator: (v) {
                        final n = int.tryParse(v?.trim() ?? '');
                        if (n == null || n < 0) return 'Min 0';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: draft.listingPrice,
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
          ),
        ),
      ),
    );
  }
}
