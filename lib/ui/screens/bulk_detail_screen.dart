import 'package:ideal_store/navigation/app_router.dart';
import 'package:ideal_store/ui/ideal_ui.dart';
import 'package:ideal_store/utils/core.dart';
import 'package:ideal_store/utils/store_currency.dart';

import '../../business/store_controller.dart';
import '../../data/models.dart';
import '../components/bulk_editor_dialog.dart';
import '../components/not_found_panel.dart';
import '../components/section_header.dart';
import '../components/store_scaffold.dart';
import '../components/store_snackbar.dart';
import '../glass/glass_ui.dart';

class BulkDetailScreen extends StatelessWidget {
  const BulkDetailScreen({required this.bulkId, super.key});

  final String bulkId;

  @override
  Widget build(BuildContext context) {
    final cubit = storeController();
    return SignalBuilder(
      builder: (context) {
        final bulk = cubit.bulkById(bulkId);

        if (bulk == null) {
          return StoreScaffold(
            title: 'Bulk',
            body: NotFoundPanel(
              title: 'Bulk shipment not found',
              onBack: () => storeRouter().pop(),
            ),
          );
        }

        final canEdit = bulk.status != BulkStatus.listed;

        return StoreScaffold(
          title: bulk.title.isEmpty ? 'Bulk shipment' : bulk.title,
          actions: [
            if (canEdit)
              IconButton(
                tooltip: 'Edit bulk',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => showEditBulkDialog(context, cubit, bulk),
              ),
          ],
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              GlassPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        StatusChip(label: bulk.status.name.toUpperCase()),
                        const Spacer(),
                        Text(
                          storeMoney.format(bulk.landedCost),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _BulkSteps(status: bulk.status),
                    if (bulk.supplierNote.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        bulk.supplierNote,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                    if (bulk.receivedSurpriseNotes.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Receive note: ${bulk.receivedSurpriseNotes}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const SectionHeader(title: 'Line items'),
              const SizedBox(height: 8),
              for (final line in bulk.lines)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: GlassPillTile(
                    title: line.description,
                    subtitle:
                        'Expected ${line.expectedCount}'
                        '${line.actualCount != null ? " · received ${line.actualCount}" : ""}'
                        '${line.listingPrice != null ? " · list ${storeMoney.format(line.listingPrice!)}" : ""}',
                    leading: const Icon(Icons.inventory_2_outlined),
                  ),
                ),
              const SizedBox(height: 16),
              if (bulk.status == BulkStatus.ordered)
                FilledButton.icon(
                  onPressed: () => _receive(context, cubit, bulk),
                  icon: const Icon(Icons.inventory),
                  label: const Text('Mark received'),
                ),
              if (bulk.status == BulkStatus.received)
                FilledButton.icon(
                  onPressed: () => cubit.listBulkToInventory(bulk.id, bulk.lines),
                  icon: const Icon(Icons.shelves),
                  label: const Text('List to inventory'),
                ),
              if (canEdit) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => showEditBulkDialog(context, cubit, bulk),
                  icon: const Icon(Icons.tune),
                  label: const Text('Edit shipment & lines'),
                ),
              ],
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
                onPressed: () => _confirmDelete(context, cubit, bulk),
                icon: const Icon(Icons.delete_outline),
                label: Text(
                  bulk.status == BulkStatus.listed
                      ? 'Remove record only'
                      : 'Delete bulk',
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _receive(
    BuildContext context,
    StoreController cubit,
    BulkPurchase bulk,
  ) async {
    final notes = TextEditingController();
    final lines = bulk.lines
        .map(
          (l) => l.copyWith(actualCount: l.actualCount ?? l.expectedCount),
        )
        .toList();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Receive bulk'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'You can adjust received quantities in Edit before listing.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: notes,
              decoration: const InputDecoration(
                labelText: 'Surprise notes',
                hintText: 'Optional receiving notes',
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Receive'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await cubit.receiveBulk(bulk.id, lines, notes.text);
      if (context.mounted) {
        showStoreSnack(context, 'Marked as received');
      }
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    StoreController cubit,
    BulkPurchase bulk,
  ) async {
    final msg = bulk.status == BulkStatus.listed
        ? 'This removes the bulk record only. Stock already listed stays in inventory.'
        : 'This permanently removes the shipment and its line items.';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete bulk?'),
        content: Text(msg),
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
      await cubit.deleteBulk(bulk);
      if (context.mounted) {
        storeRouter().pop();
        showStoreSnack(context, 'Bulk deleted');
      }
    }
  }
}

class _BulkSteps extends StatelessWidget {
  const _BulkSteps({required this.status});

  final BulkStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final steps = BulkStatus.values;
    final current = steps.indexOf(status);

    return Row(
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 2,
                color: i <= current
                    ? scheme.primary
                    : scheme.outlineVariant,
              ),
            ),
          Column(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: i <= current
                    ? scheme.primaryContainer
                    : scheme.surfaceContainerHighest,
                foregroundColor: i <= current
                    ? scheme.onPrimaryContainer
                    : scheme.onSurfaceVariant,
                child: Text('${i + 1}', style: const TextStyle(fontSize: 12)),
              ),
              const SizedBox(height: 4),
              Text(
                steps[i].name,
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ],
      ],
    );
  }
}