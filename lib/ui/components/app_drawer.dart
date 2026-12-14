import 'package:ideal_store/navigation/app_router.dart';
import 'package:ideal_store/ui/ideal_ui.dart';
import 'package:ideal_store/utils/core.dart';

import '../../business/store_controller.dart';
import '../brand/brand.dart';
import '../glass/glass_ui.dart';
import '../shop/shop_desk_page.dart';

class IdealStoreDrawer extends SignalConsumer {
  const IdealStoreDrawer({
    required this.activeDeskPage,
    required this.onSelectDeskPage,
    super.key,
  });

  final ShopDeskPage activeDeskPage;
  final ValueChanged<ShopDeskPage> onSelectDeskPage;

  @override
  Widget build(BuildContext context) {
    final cubit = storeController();
    return SignalConsumer.builder(
      builder: (context) {
        final profile = cubit.storeProfile.value;
        final scheme = Theme.of(context).colorScheme;

        return Drawer(
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                  child: GlassPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const BrandMark(size: 44, borderRadius: 22),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    profile.storeName,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    profile.managerName,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 18,
                              color: scheme.outline,
                            ),
                            const SizedBox(width: 4),
                            Text(profile.city.displayName),
                          ],
                        ),
                        const SizedBox(height: 10),
                        WorthBadge(label: 'Stock ${cubit.inventoryWorth}'),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Text(
                    'Desks',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: scheme.outline,
                    ),
                  ),
                ),
                _deskTile(
                  context,
                  ShopDeskPage.salesLedger,
                  Icons.receipt_long,
                ),
                _deskTile(
                  context,
                  ShopDeskPage.clientRegister,
                  Icons.people_outline,
                ),
                _deskTile(
                  context,
                  ShopDeskPage.stockLedger,
                  Icons.inventory_2_outlined,
                ),
                _deskTile(
                  context,
                  ShopDeskPage.bulkDock,
                  Icons.local_shipping_outlined,
                ),
                const Spacer(),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: const Text('Profile'),
                  onTap: () {
                    Navigator.pop(context);
                    storeRouter().push(const ProfileRoute());
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.settings_outlined),
                  title: const Text('Settings'),
                  onTap: () {
                    Navigator.pop(context);
                    storeRouter().push(const SettingsRoute());
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _deskTile(BuildContext context, ShopDeskPage page, IconData icon) {
    final selected = page == activeDeskPage;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        selected: selected,
        selectedTileColor: Theme.of(context).colorScheme.primaryContainer
            .withValues(alpha: 0.45),
        leading: Icon(selected ? icon : icon),
        title: Text(page.title),
        subtitle: Text(page.tabLabel),
        trailing: selected ? const Icon(Icons.chevron_right) : null,
        onTap: () {
          onSelectDeskPage(page);
          Navigator.pop(context);
        },
      ),
    );
  }
}
