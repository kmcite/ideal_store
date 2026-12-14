import 'package:ideal_store/business/store_controller.dart';
import 'package:ideal_store/ui/ideal_ui.dart';
import 'package:ideal_store/utils/core.dart';
import 'package:ideal_store/utils/store_currency.dart';
import 'package:intl/intl.dart';

import '../../data/models.dart';
import '../glass/glass_ui.dart';
import '../share/share_helpers.dart';
import 'section_header.dart';
import 'store_sheet.dart';
import 'store_snackbar.dart';

/// Full account view: totals, timeline of sales & payments, record payment.
Future<void> showCustomerDetailSheet(BuildContext context, Customer customer) {
  return showStoreSheet<void>(
    context,
    builder: (ctx) => _CustomerDetailSheet(customer: customer),
  );
}

class _CustomerDetailSheet extends StatefulWidget {
  const _CustomerDetailSheet({required this.customer});

  final Customer customer;

  @override
  State<_CustomerDetailSheet> createState() => _CustomerDetailSheetState();
}

class _CustomerDetailSheetState extends State<_CustomerDetailSheet> {
  static final _when = DateFormat.MMMd().add_jm();

  final _paymentAmount = TextEditingController();
  String? _expandedSaleId;
  bool _savingPayment = false;

  @override
  void dispose() {
    _paymentAmount.dispose();
    super.dispose();
  }

  List<_TimelineEntry> _timeline(StoreController cubit) {
    final id = widget.customer.id;
    final entries = <_TimelineEntry>[
      for (final o in cubit.customerAccountOrders(id)) _TimelineEntry.sale(o),
      for (final p in cubit.customerPayments(id)) _TimelineEntry.payment(p),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return entries;
  }

  @override
  Widget build(BuildContext context) {
    final cubit = storeController();
    return SignalConsumer.builder(
      builder: (context) {
        final customer =
            cubit.customers.value
                .where((c) => c.id == widget.customer.id)
                .firstOrNull ??
            widget.customer;

        final charged = cubit.customerTotalCharged(customer.id);
        final received = cubit.customerTotalReceived(customer.id);
        final balance = cubit.customerBalanceDue(customer.id);
        final due = balance > 0.01;
        final timeline = _timeline(cubit);
        final scheme = Theme.of(context).colorScheme;
        final maxH = MediaQuery.sizeOf(context).height * 0.88;

        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxH),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  PersonGlyph(name: customer.name, owes: due),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          customer.name,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        if (customer.email.isNotEmpty)
                          Text(
                            customer.email,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Share account',
                    icon: const Icon(Icons.share_outlined),
                    onPressed: () => shareClientAccount(
                      customer: customer,
                      profile: cubit.storeProfile.value,
                      balance: balance,
                      orders: cubit.customerAccountOrders(customer.id),
                      payments: cubit.customerPayments(customer.id),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              GlassPanel(
                child: Row(
                  children: [
                    Expanded(
                      child: _StatTile(
                        label: 'Charged',
                        value: storeMoney.format(charged),
                        icon: Icons.receipt_long_outlined,
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 44,
                      color: scheme.outlineVariant,
                    ),
                    Expanded(
                      child: _StatTile(
                        label: 'Paid',
                        value: storeMoney.format(received),
                        icon: Icons.payments_outlined,
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 44,
                      color: scheme.outlineVariant,
                    ),
                    Expanded(
                      child: _StatTile(
                        label: 'Balance',
                        value: storeMoney.format(balance),
                        icon: Icons.account_balance_wallet_outlined,
                        highlight: due,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SectionHeader(
                title: 'Activity',
                subtitle: timeline.isEmpty
                    ? 'No account sales or payments yet'
                    : '${timeline.length} entries',
              ),
              const SizedBox(height: 8),
              Expanded(
                child: timeline.isEmpty
                    ? Center(
                        child: Text(
                          'Account sales and payments will show here.',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: scheme.onSurfaceVariant),
                          textAlign: TextAlign.center,
                        ),
                      )
                    : ListView.builder(
                        itemCount: timeline.length,
                        itemBuilder: (context, i) {
                          final entry = timeline[i];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: switch (entry) {
                              _SaleEntry(:final order) => _SaleTile(
                                order: order,
                                when: _when,
                                money: storeMoney,
                                expanded: _expandedSaleId == order.id,
                                onTap: () => setState(() {
                                  _expandedSaleId = _expandedSaleId == order.id
                                      ? null
                                      : order.id;
                                }),
                              ),
                              _PaymentEntry(:final payment) => _PaymentTile(
                                payment: payment,
                                when: _when,
                                money: storeMoney,
                              ),
                            },
                          );
                        },
                      ),
              ),
              const Divider(height: 24),
              TextField(
                controller: _paymentAmount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Record payment',
                  hintText: 'Amount received',
                  prefixIcon: Icon(Icons.add_card_outlined),
                  prefixText: storeCurrencyPrefix,
                ),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: _savingPayment
                    ? null
                    : () async {
                        setState(() => _savingPayment = true);
                        try {
                          final err = await cubit.recordCustomerPayment(
                            customerId: customer.id,
                            amount: double.tryParse(_paymentAmount.text) ?? 0,
                          );
                          if (!mounted) return;
                          if (err != null) {
                            showStoreSnack(context, err, isError: true);
                          } else {
                            _paymentAmount.clear();
                            showStoreSnack(context, 'Payment recorded');
                          }
                        } finally {
                          if (mounted) setState(() => _savingPayment = false);
                        }
                      },
                icon: _savingPayment
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check),
                label: Text(_savingPayment ? 'Saving…' : 'Save payment'),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: scheme.error),
                onPressed: () => _confirmDelete(context, cubit, customer),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Delete person'),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    StoreController cubit,
    Customer customer,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Delete person?'),
        content: Text(
          'Remove ${customer.name} from your people list. Sales and '
          'payments stay in history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await cubit.deleteCustomer(customer);
      if (context.mounted) Navigator.pop(context);
    }
  }
}

class _StatTile extends SignalConsumer {
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    this.highlight = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = highlight ? scheme.tertiary : scheme.primary;
    return Column(
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: highlight ? scheme.tertiary : null,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _SaleTile extends SignalConsumer {
  const _SaleTile({
    required this.order,
    required this.when,
    required this.money,
    required this.expanded,
    required this.onTap,
  });

  final StoreOrder order;
  final DateFormat when;
  final NumberFormat money;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GlassPanel(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: scheme.primaryContainer,
                  foregroundColor: scheme.onPrimaryContainer,
                  child: const Icon(Icons.receipt_outlined, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sale · ${money.format(order.total)}',
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        '${when.format(DateTime.fromMillisecondsSinceEpoch(order.createdAt))}'
                        ' · ${order.lines.length} items',
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                Icon(
                  expanded ? Icons.expand_less : Icons.expand_more,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
            if (expanded) ...[
              const SizedBox(height: 10),
              const Divider(height: 1),
              const SizedBox(height: 8),
              for (final line in order.lines)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      Text(
                        '${line.quantity}×',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      const SizedBox(width: 6),
                      Expanded(child: Text(line.productName)),
                      Text(money.format(line.unitPrice * line.quantity)),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PaymentTile extends SignalConsumer {
  const _PaymentTile({
    required this.payment,
    required this.when,
    required this.money,
  });

  final CustomerPayment payment;
  final DateFormat when;
  final NumberFormat money;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GlassPillTile(
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: scheme.secondaryContainer,
        foregroundColor: scheme.onSecondaryContainer,
        child: const Icon(Icons.south_west, size: 18),
      ),
      title: 'Payment · ${money.format(payment.amount)}',
      subtitle:
          '${when.format(DateTime.fromMillisecondsSinceEpoch(payment.createdAt))}'
          '${payment.note.isNotEmpty ? " · ${payment.note}" : ""}',
    );
  }
}

sealed class _TimelineEntry {
  const _TimelineEntry(this.createdAt);

  final int createdAt;

  factory _TimelineEntry.sale(StoreOrder order) = _SaleEntry;
  factory _TimelineEntry.payment(CustomerPayment payment) = _PaymentEntry;
}

final class _SaleEntry extends _TimelineEntry {
  _SaleEntry(this.order) : super(order.createdAt);
  final StoreOrder order;
}

final class _PaymentEntry extends _TimelineEntry {
  _PaymentEntry(this.payment) : super(payment.createdAt);
  final CustomerPayment payment;
}

extension<T> on Iterable<T> {
  T? get firstOrNull {
    final i = iterator;
    return i.moveNext() ? i.current : null;
  }
}
