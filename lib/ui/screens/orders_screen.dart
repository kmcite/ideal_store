import 'package:ideal_store/ui/ideal_ui.dart';
import 'package:ideal_store/utils/core.dart';
import 'package:ideal_store/utils/store_currency.dart';
import 'package:intl/intl.dart';

import '../../business/store_controller.dart';
import '../../data/models.dart';
import '../components/empty_state.dart';
import '../components/store_sheet.dart';
import '../glass/glass_ui.dart';
import '../share/share_helpers.dart';
import '../theme/app_theme.dart';

class OrdersScreen extends SignalConsumer {
  const OrdersScreen({super.key});

  static final _when = DateFormat.MMMd().add_jm();

  @override
  Widget build(BuildContext context) {
    final cubit = storeController();
    return SignalConsumer.builder(
      builder: (context) {
        final orders = cubit.orders.value;
        final today = cubit.todaysOrders;
        final todayTotal = cubit.todaysSalesTotal;

        if (orders.isEmpty) {
          return EmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'No sales yet',
            message: 'Cash and account sales from the counter appear here.',
            actionLabel: 'Open register',
            onAction: cubit.openCounterSale,
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: GlassPanel(
                child: Row(
                  children: [
                    const Icon(Icons.today_outlined),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Today',
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          Text(
                            '${today.length} sales · ${storeMoney.format(todayTotal)}',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: cubit.openCounterSale,
                      icon: const Icon(Icons.point_of_sale),
                      label: const Text('Sell'),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, deskListBottomInset),
                itemCount: orders.length,
                itemBuilder: (context, i) {
                  final order = orders[i];
                  final scheme = Theme.of(context).colorScheme;
                  final isToday = today.any((t) => t.id == order.id);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: GlassPillTile(
                      leading: CircleAvatar(
                        backgroundColor: order.isCashSale
                            ? scheme.primaryContainer
                            : scheme.tertiaryContainer,
                        foregroundColor: order.isCashSale
                            ? scheme.onPrimaryContainer
                            : scheme.onTertiaryContainer,
                        child: Icon(
                          order.isCashSale
                              ? Icons.payments_outlined
                              : Icons.person_outline,
                        ),
                      ),
                      title: order.isCashSale
                          ? 'Cash ${storeMoney.format(order.total)}'
                          : '${order.customerName ?? "Account"} · ${storeMoney.format(order.total)}',
                      subtitle:
                          '${_when.format(DateTime.fromMillisecondsSinceEpoch(order.createdAt))}'
                          ' · ${order.lines.length} items'
                          '${isToday ? "" : ""}',
                      onTap: () => _showOrder(context, order, cubit),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isToday)
                            const Padding(
                              padding: EdgeInsets.only(right: 4),
                              child: StatusChip(label: 'Today'),
                            ),
                          IconButton(
                            icon: const Icon(Icons.share_outlined),
                            onPressed: () => shareSaleReceipt(
                              order,
                              cubit.storeProfile.value,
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

  void _showOrder(
    BuildContext context,
    StoreOrder order,
    StoreController cubit,
  ) {
    showStoreSheet<void>(context, builder: (ctx) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Sale details', style: Theme.of(ctx).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            order.isCashSale
                ? 'Cash sale'
                : 'Account · ${order.customerName ?? "—"}',
            style: Theme.of(ctx).textTheme.bodyMedium,
          ),
          Text(
            _when.format(DateTime.fromMillisecondsSinceEpoch(order.createdAt)),
            style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
              color: Theme.of(ctx).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          GlassPanel(
            child: Column(
              children: [
                for (final line in order.lines)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Text(
                          '${line.quantity}×',
                          style: Theme.of(ctx).textTheme.titleSmall,
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Text(line.productName)),
                        Text(storeMoney.format(line.unitPrice * line.quantity)),
                      ],
                    ),
                  ),
                const Divider(height: 20),
                Row(
                  children: [
                    Text('Total', style: Theme.of(ctx).textTheme.titleMedium),
                    const Spacer(),
                    Text(
                      storeMoney.format(order.total),
                      style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () =>
                      shareSaleReceipt(order, cubit.storeProfile.value),
                  icon: const Icon(Icons.share_outlined),
                  label: const Text('Share receipt'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    cubit.deleteOrder(order);
                    Navigator.pop(ctx);
                  },
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete'),
                ),
              ),
            ],
          ),
        ],
      );
    });
  }
}