import 'package:ideal_store/navigation/app_router.dart';
import 'package:ideal_store/ui/ideal_ui.dart';
import 'package:ideal_store/utils/core.dart';
import 'package:ideal_store/utils/store_currency.dart';

import '../../business/store_controller.dart';
import '../../data/models.dart';
import '../components/desk_list_toolbar.dart';
import '../components/empty_state.dart';
import '../components/frosted_search_field.dart';
import '../components/store_snackbar.dart';
import '../glass/glass_ui.dart';
import '../theme/app_theme.dart';

class ProductsScreen extends SignalConsumer {
  const ProductsScreen({this.embeddedInDesk = false, super.key});

  final bool embeddedInDesk;

  @override
  Widget build(BuildContext context) {
    final cubit = storeController();
    final items = cubit.filteredProducts;

    return Column(
      children: [
        DeskListToolbar(
          search: FrostedSearchField(
            hint: 'Search inventory…',
            onChanged: cubit.setProductQuery,
          ),
          actions: [
            IconButton.filledTonal(
              onPressed: () => storeRouter().push(const AddProductRoute()),
              icon: const Icon(Icons.add),
              tooltip: 'Add item',
            ),
            IconButton(
              onPressed: cubit.toggleProductGrid,
              icon: Icon(
                cubit.productGrid.value ? Icons.view_list : Icons.grid_view,
              ),
              tooltip: cubit.productGrid.value ? 'List view' : 'Grid view',
            ),
          ],
        ),
        Expanded(
          child: items.isEmpty
              ? EmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: 'No inventory',
                  message: cubit.productQuery.value.isEmpty
                      ? 'Add your first product or receive bulk stock.'
                      : 'Nothing matches “${cubit.productQuery.value}”.',
                  actionLabel: cubit.productQuery.value.isEmpty
                      ? 'Add product'
                      : null,
                  onAction: cubit.productQuery.value.isEmpty
                      ? () => storeRouter().push(const AddProductRoute())
                      : null,
                )
              : cubit.productGrid.value
              ? GridView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    16,
                    0,
                    16,
                    deskListBottomInset,
                  ),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.92,
                  ),
                  itemCount: items.length,
                  itemBuilder: (context, i) =>
                      _productCard(context, cubit, items[i]),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    16,
                    0,
                    16,
                    deskListBottomInset,
                  ),
                  itemCount: items.length,
                  itemBuilder: (context, i) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _productTile(context, cubit, items[i]),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _productCard(BuildContext context, StoreController cubit, Product p) {
    final low = p.stock <= 5;
    return GlassPillTile(
      title: p.name,
      subtitle:
          '${p.brand}\n${storeMoneyWhole.format(p.price)} · ${p.stock} left',
      leading: ProductGlyph(name: p.name, lowStock: low),
      onTap: () => storeRouter().push(ProductDetailRoute(productId: p.id)),
      trailing: IconButton(
        icon: const Icon(Icons.point_of_sale),
        onPressed: () => cubit.openCounterSale(seedProductId: p.id),
      ),
    );
  }

  Widget _productTile(BuildContext context, StoreController cubit, Product p) {
    final low = p.stock <= 5;
    return GlassPillTile(
      title: p.name,
      subtitle:
          '${p.brand} · stock ${p.stock} · ${storeMoneyWhole.format(p.price)}',
      leading: ProductGlyph(name: p.name, lowStock: low),
      accent: low ? Theme.of(context).colorScheme.error : null,
      onTap: () => storeRouter().push(ProductDetailRoute(productId: p.id)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (low) const StatusChip(label: 'Low'),
          IconButton(
            icon: const Icon(Icons.shopping_cart_checkout_outlined),
            onPressed: () => cubit.openCounterSale(seedProductId: p.id),
            tooltip: 'Sell',
          ),
          IconButton(
            icon: const Icon(Icons.flash_on_outlined),
            onPressed: () async {
              final err = await cubit.quickCashSale(p.id);
              if (!context.mounted) return;
              if (err != null) {
                showStoreSnack(context, err, isError: true);
              } else {
                showStoreSnack(context, 'Cash sale recorded');
              }
            },
            tooltip: 'Quick cash sale',
          ),
        ],
      ),
    );
  }
}
