import 'package:ideal_store/utils/core.dart';
import 'package:ideal_store/ui/ideal_ui.dart';

import '../shop/shop_desk_page.dart';

class DeskTabStrip extends SignalConsumer {
  const DeskTabStrip({
    required this.selectedIndex,
    required this.onSelected,
    super.key,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _icons = [
    Icons.receipt_long_outlined,
    Icons.people_outline,
    Icons.inventory_2_outlined,
    Icons.local_shipping_outlined,
  ];

  @override
  Widget build(BuildContext context) {
    final pages = ShopDeskPage.values;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          for (var i = 0; i < pages.length; i++)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                avatar: Icon(
                  _icons[i],
                  size: 18,
                  color: i == selectedIndex
                      ? Theme.of(context).colorScheme.onPrimaryContainer
                      : null,
                ),
                label: Text(pages[i].tabLabel),
                selected: i == selectedIndex,
                onSelected: (_) => onSelected(i),
                showCheckmark: false,
              ),
            ),
        ],
      ),
    );
  }
}
