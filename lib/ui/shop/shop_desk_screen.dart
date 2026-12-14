import 'package:ideal_store/business/counter_sale_controller.dart';
import 'package:ideal_store/business/store_controller.dart';
import 'package:ideal_store/navigation/app_router.dart';
import 'package:ideal_store/ui/ideal_ui.dart';
import 'package:ideal_store/utils/core.dart';

import '../brand/brand.dart';
import '../components/app_drawer.dart';
import '../components/desk_background.dart';
import '../components/desk_tab_strip.dart';
import '../glass/glass_ui.dart';
import '../screens/bulks_screen.dart';
import '../screens/counter_sale_sheet.dart';
import '../screens/customers_screen.dart';
import '../screens/orders_screen.dart';
import '../screens/products_screen.dart';
import 'shop_desk_page.dart';

class ShopDeskScreen extends StatefulWidget {
  const ShopDeskScreen({super.key});

  @override
  State<ShopDeskScreen> createState() => _ShopDeskScreenState();
}

class _ShopDeskScreenState extends State<ShopDeskScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  late final PageController _pageController;
  late final Effect _saleEffect;
  bool _presentingSale = false;

  @override
  void initState() {
    super.initState();
    final cubit = storeController();
    _pageController = PageController(
      initialPage: cubit.deskPageIndex.value,
    );
    _saleEffect = Effect(_onStoreChanged);
  }

  @override
  void dispose() {
    _saleEffect.dispose();
    _pageController.dispose();
    super.dispose();
  }

  /// Presents the counter-sale sheet whenever the store flags it open.
  /// Re-runs on every store-state change; the flag guards re-entry.
  void _onStoreChanged() {
    final cubit = storeController();
    if (!cubit.counterSaleOpen.value || _presentingSale) return;
    _presentingSale = true;
    counterSaleController().reset(
      seedProductId: cubit.counterSaleSeedProductId.value,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _openSaleSheet());
  }

  Future<void> _openSaleSheet() async {
    if (!mounted) return;
    final cubit = storeController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => CounterSaleSheet(
        onDismiss: () => Navigator.pop(ctx),
      ),
    );
    if (mounted) {
      _presentingSale = false;
      cubit.closeCounterSale();
      counterSaleController().reset();
    }
  }

  void _syncPage(int index) {
    final cubit = storeController();
    if (cubit.deskPageIndex.value != index) {
      cubit.selectDeskPage(index);
    }
    if (_pageController.hasClients && _pageController.page?.round() != index) {
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = storeController();
    return SignalConsumer.builder(
      builder: (context) {
        final pages = ShopDeskPage.values;
        final active = pages[cubit.deskPageClamped];
        final profile = cubit.storeProfile.value;

        return Scaffold(
          key: _scaffoldKey,
          extendBody: true,
          drawer: IdealStoreDrawer(
            activeDeskPage: active,
            onSelectDeskPage: (page) => _syncPage(page.index),
          ),
          body: Stack(
            children: [
              const Positioned.fill(child: DeskBackground()),
              SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.menu),
                            tooltip: 'Menu',
                            onPressed: () =>
                                _scaffoldKey.currentState?.openDrawer(),
                          ),
                          const BrandMark(size: 36, borderRadius: 10),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  profile.storeName,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  active.title,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          WorthBadge(label: cubit.inventoryWorth),
                          const SizedBox(width: 4),
                          IconButton(
                            icon: const Icon(Icons.settings_outlined),
                            tooltip: 'Settings',
                            onPressed: () =>
                                storeRouter().push(const SettingsRoute()),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    DeskTabStrip(
                      selectedIndex: cubit.deskPageIndex.value,
                      onSelected: _syncPage,
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: PageView(
                        controller: _pageController,
                        onPageChanged: cubit.selectDeskPage,
                        children: const [
                          OrdersScreen(),
                          CustomersScreen(),
                          ProductsScreen(embeddedInDesk: true),
                          BulksScreen(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (cubit.loading.value)
                const Positioned.fill(
                  child: ColoredBox(
                    color: Color(0x22000000),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: cubit.deskPageIndex.value,
            onDestinationSelected: _syncPage,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long),
                label: 'Sales',
              ),
              NavigationDestination(
                icon: Icon(Icons.people_outline),
                selectedIcon: Icon(Icons.people),
                label: 'People',
              ),
              NavigationDestination(
                icon: Icon(Icons.inventory_2_outlined),
                selectedIcon: Icon(Icons.inventory_2),
                label: 'Stock',
              ),
              NavigationDestination(
                icon: Icon(Icons.local_shipping_outlined),
                selectedIcon: Icon(Icons.local_shipping),
                label: 'Bulk',
              ),
            ],
          ),
          floatingActionButton: cubit.deskPageIndex.value == 0
              ? FloatingActionButton.extended(
                  onPressed: cubit.openCounterSale,
                  icon: const Icon(Icons.point_of_sale),
                  label: const Text('Sell'),
                )
              : null,
          floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
        );
      },
    );
  }
}
