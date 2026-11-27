import 'package:ideal_store/ui/ideal_ui.dart';
import 'package:ideal_store/utils/core.dart';
import 'package:ideal_store/utils/store_currency.dart';

import '../../business/store_controller.dart';
import '../components/add_customer_dialog.dart';
import '../components/customer_detail_sheet.dart';
import '../components/desk_list_toolbar.dart';
import '../components/empty_state.dart';
import '../components/frosted_search_field.dart';
import '../glass/glass_ui.dart';
import '../share/share_helpers.dart';
import '../theme/app_theme.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = storeController();
    return SignalBuilder(
      builder: (context) {
        final items = cubit.filteredCustomers;

        return Column(
          children: [
            DeskListToolbar(
              search: FrostedSearchField(
                hint: 'Search people…',
                controller: _search,
                onChanged: cubit.setCustomerQuery,
                onClear: () => setState(() {}),
              ),
              actions: [
                FilledButton.tonalIcon(
                  onPressed: () => showAddCustomerDialog(context, cubit),
                  icon: const Icon(Icons.person_add_outlined),
                  label: const Text('Add'),
                ),
              ],
            ),
            Expanded(
              child: items.isEmpty
                  ? EmptyState(
                      icon: Icons.people_outline,
                      title: 'No people',
                      message: cubit.customerQuery.value.isEmpty
                          ? 'Register clients for account sales.'
                          : 'No match for “${cubit.customerQuery.value}”.',
                      actionLabel: cubit.customerQuery.value.isEmpty
                          ? 'Add person'
                          : null,
                      onAction: cubit.customerQuery.value.isEmpty
                          ? () => showAddCustomerDialog(context, cubit)
                          : null,
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                        16,
                        0,
                        16,
                        deskListBottomInset,
                      ),
                      itemCount: items.length,
                      itemBuilder: (context, i) {
                        final c = items[i];
                        final balance = cubit.customerBalanceDue(c.id);
                        final due = balance > 0.01;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: GlassPillTile(
                            leading: PersonGlyph(name: c.name, owes: due),
                            title: c.name,
                            subtitle: c.email.isEmpty
                                ? (due
                                      ? 'Owes ${storeMoney.format(balance)}'
                                      : 'Settled up')
                                : '${c.email}${due ? " · owes ${storeMoney.format(balance)}" : ""}',
                            accent: due
                                ? Theme.of(context).colorScheme.tertiary
                                : null,
                            onTap: () => showCustomerDetailSheet(context, c),
                            trailing: IconButton(
                              icon: const Icon(Icons.share_outlined),
                              onPressed: () => shareClientAccount(
                                customer: c,
                                profile: cubit.storeProfile.value,
                                balance: balance,
                                orders: cubit.customerAccountOrders(c.id),
                                payments: cubit.customerPayments(c.id),
                              ),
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

}
