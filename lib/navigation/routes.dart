import 'package:ideal_store/ui/ideal_ui.dart';
import 'package:ideal_store/ui/screens/add_customer_screen.dart';
import 'package:ideal_store/ui/screens/add_product_screen.dart';
import 'package:ideal_store/ui/screens/bulk_detail_screen.dart';
import 'package:ideal_store/ui/screens/bulk_editor_screen.dart';
import 'package:ideal_store/ui/screens/product_detail_screen.dart';
import 'package:ideal_store/ui/screens/profile_screen.dart';
import 'package:ideal_store/ui/screens/receive_bulk_screen.dart';
import 'package:ideal_store/ui/screens/settings_screen.dart';
import 'package:ideal_store/ui/shop/shop_desk_screen.dart';
import 'package:ideal_store/utils/app_router.dart';

/// Desk home — the tabbed inventory workspace.
class HomeRoute extends StoreRoute {
  const HomeRoute({super.key});

  @override
  Widget build(BuildContext context) => const ShopDeskScreen();
}

class ProductDetailRoute extends StoreRoute {
  const ProductDetailRoute({required this.productId, super.key});

  final String productId;

  @override
  String get pageKey => 'product:$productId';

  @override
  Widget build(BuildContext context) =>
      ProductDetailScreen(productId: productId);
}

class BulkDetailRoute extends StoreRoute {
  const BulkDetailRoute({required this.bulkId, super.key});

  final String bulkId;

  @override
  String get pageKey => 'bulk:$bulkId';

  @override
  Widget build(BuildContext context) => BulkDetailScreen(bulkId: bulkId);
}

class ProfileRoute extends StoreRoute {
  const ProfileRoute({super.key});

  @override
  Widget build(BuildContext context) => const ProfileScreen();
}

class SettingsRoute extends StoreRoute {
  const SettingsRoute({super.key});

  @override
  Widget build(BuildContext context) => const SettingsScreen();
}

class AddProductRoute extends StoreRoute {
  const AddProductRoute({super.key});

  @override
  Widget build(BuildContext context) => const AddProductScreen();
}

class AddCustomerRoute extends StoreRoute {
  const AddCustomerRoute({super.key});

  @override
  Widget build(BuildContext context) => const AddCustomerScreen();
}

class PlaceBulkRoute extends StoreRoute {
  const PlaceBulkRoute({super.key});

  @override
  Widget build(BuildContext context) => const BulkEditorScreen();
}

class EditBulkRoute extends StoreRoute {
  const EditBulkRoute({required this.bulkId, super.key});

  final String bulkId;

  @override
  String get pageKey => 'bulk-edit:$bulkId';

  @override
  Widget build(BuildContext context) => BulkEditorScreen(bulkId: bulkId);
}

class ReceiveBulkRoute extends StoreRoute {
  const ReceiveBulkRoute({required this.bulkId, super.key});

  final String bulkId;

  @override
  String get pageKey => 'bulk-receive:$bulkId';

  @override
  Widget build(BuildContext context) => ReceiveBulkScreen(bulkId: bulkId);
}
