import 'package:ideal_store/navigation/app_router.dart';
import 'package:ideal_store/ui/ideal_ui.dart';
import 'package:ideal_store/utils/core.dart';
import 'package:ideal_store/utils/store_currency.dart';

import '../../business/store_controller.dart';
import '../../data/models.dart';
import '../components/desk_list_toolbar.dart';
import '../components/empty_state.dart';
import '../components/bulk_editor_dialog.dart';
import '../components/store_snackbar.dart';
import '../glass/glass_ui.dart';
import '../theme/app_theme.dart';

class BulksScreen extends StatelessWidget {
  const BulksScreen({super.key});

  Color _statusColor(BuildContext context, BulkStatus status) {
    final scheme = Theme.of(context).colorScheme;
    return switch (status) {
      BulkStatus.ordered => scheme.primary,
      BulkStatus.received => scheme.tertiary,
      BulkStatus.listed => scheme.secondary,
    };
  }

  @override
  Widget build(BuildContext context) {
    final cubit = storeController();
    return SignalBuilder(
      builder: (context) {
        final bulks = cubit.bulks.value;

        return Column(
          children: [
            DeskListToolbar(
              actions: [
                FilledButton.icon(
                  onPressed: () => showPlaceBulkDialog(context, cubit),
                  icon: const Icon(Icons.add),
                  label: const Text('New bulk order'),
                ),
              ],
            ),
            Expanded(
              child: bulks.isEmpty
                  ? EmptyState(
                      icon: Icons.local_shipping_outlined,
                      title: 'No bulk shipments',
                      message: 'Track wholesale orders from supplier to shelf.',
                      actionLabel: 'Place order',
                      onAction: () => showPlaceBulkDialog(context, cubit),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                        16,
                        0,
                        16,
                        deskListBottomInset,
                      ),
                      itemCount: bulks.length,
                      itemBuilder: (context, i) {
                        final bulk = bulks[i];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: GlassPillTile(
                            leading: Icon(
                              Icons.inventory,
                              color: _statusColor(context, bulk.status),
                            ),
                            title: bulk.title.isEmpty
                                ? 'Bulk shipment'
                                : bulk.title,
                            subtitle:
                                '${bulk.expectedUnits} expected · landed ${storeMoneyWhole.format(bulk.landedCost)}',
                            accent: _statusColor(context, bulk.status),
                            onTap: () => storeRouter().push(
                              BulkDetailRoute(bulkId: bulk.id),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                StatusChip(
                                  label: bulk.status.name.toUpperCase(),
                                  color: _statusColor(context, bulk.status),
                                ),
                                if (bulk.status != BulkStatus.listed)
                                  IconButton(
                                    tooltip: 'Delete bulk',
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () => _confirmDeleteBulk(
                                      context,
                                      cubit,
                                      bulk,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _confirmDeleteBulk(
    BuildContext context,
    StoreController cubit,
    BulkPurchase bulk,
  ) async {
    final title = bulk.title.isEmpty ? 'this bulk' : bulk.title;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete bulk?'),
        content: Text('Remove $title from shipments.'),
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
        showStoreSnack(context, 'Bulk deleted');
      }
    }
  }
}
