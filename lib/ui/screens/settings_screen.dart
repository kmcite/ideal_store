import 'package:ideal_store/ui/ideal_ui.dart';
import 'package:ideal_store/utils/core.dart';

import '../../business/counter_sale_controller.dart';
import '../../business/store_controller.dart';
import '../../data/models.dart';
import '../components/section_header.dart';
import '../components/store_scaffold.dart';
import '../components/store_snackbar.dart';
import '../glass/glass_ui.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = storeController();
    return SignalBuilder(
      builder: (context) {
        final themeMode = cubit.storeProfile.value.themeMode;
        final followsSystem = cubit.followsSystemTheme;
        final busy = cubit.loading.value;
        final scheme = Theme.of(context).colorScheme;
        final platformBrightness = MediaQuery.platformBrightnessOf(context);

        final nProducts = cubit.products.value.length;
        final nCustomers = cubit.customers.value.length;
        final nOrders = cubit.orders.value.length;
        final nBulks = cubit.bulks.value.length;
        final nPayments = cubit.payments.value.length;
        final profile = cubit.storeProfile.value;
        final profileDefault = _isDefaultProfile(profile);
        final storeEmpty = nProducts == 0 &&
            nCustomers == 0 &&
            nOrders == 0 &&
            nBulks == 0 &&
            nPayments == 0 &&
            profileDefault;

        return StoreScaffold(
          title: 'Settings',
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              GlassPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: SectionHeader(
                            title: 'Appearance',
                            subtitle: followsSystem
                                ? 'Follows your device (${platformBrightness == Brightness.dark ? 'dark' : 'light'} now)'
                                : 'You choose light or dark',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'System',
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            Switch(
                              value: followsSystem,
                              onChanged: (on) => cubit.setFollowSystemTheme(
                                on,
                                platformBrightness,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (!followsSystem) ...[
                      const SizedBox(height: 8),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHighest.withValues(
                            alpha: 0.45,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.light_mode_outlined,
                                size: 20,
                                color: themeMode == ThemeMode.light
                                    ? scheme.primary
                                    : scheme.onSurfaceVariant,
                              ),
                              Expanded(
                                child: Switch(
                                  value: themeMode == ThemeMode.dark,
                                  onChanged: (dark) =>
                                      cubit.setManualLightDark(dark: dark),
                                ),
                              ),
                              Icon(
                                Icons.dark_mode_outlined,
                                size: 20,
                                color: themeMode == ThemeMode.dark
                                    ? scheme.primary
                                    : scheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              GlassPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SectionHeader(
                      title: 'Data',
                      subtitle: 'Tap delete on a row — other apps are untouched',
                    ),
                    const SizedBox(height: 8),
                    _ClearDataRow(
                      busy: busy,
                      enabled: nProducts > 0,
                      title: 'Products',
                      subtitle: nProducts == 0
                          ? 'Nothing to clear'
                          : '$nProducts in inventory',
                      icon: Icons.inventory_2_outlined,
                      onDelete: () => _confirmDelete(
                        context,
                        title: 'Delete all products?',
                        body:
                            'Every product is removed from inventory. '
                            'This cannot be undone.',
                        onConfirm: () async {
                          await cubit.clearSelectedData(products: true);
                          counterSaleController().reset();
                        },
                        successMessage: 'Products cleared',
                      ),
                    ),
                    const SizedBox(height: 8),
                    _ClearDataRow(
                      busy: busy,
                      enabled: nCustomers > 0,
                      title: 'Customers',
                      subtitle: nCustomers == 0
                          ? 'Nothing to clear'
                          : '$nCustomers on file',
                      icon: Icons.people_outline,
                      onDelete: () => _confirmDelete(
                        context,
                        title: 'Delete all customers?',
                        body:
                            'Customer contacts are removed. Orders and '
                            'payments stay unless you clear sales data.',
                        onConfirm: () =>
                            cubit.clearSelectedData(customers: true),
                        successMessage: 'Customers cleared',
                      ),
                    ),
                    const SizedBox(height: 8),
                    _ClearDataRow(
                      busy: busy,
                      enabled: nOrders + nPayments > 0,
                      title: 'Sales & payments',
                      subtitle: nOrders + nPayments == 0
                          ? 'Nothing to clear'
                          : '$nOrders sales · $nPayments payments',
                      icon: Icons.receipt_long_outlined,
                      onDelete: () => _confirmDelete(
                        context,
                        title: 'Delete sales history?',
                        body:
                            'All orders and payment records are removed. '
                            'Customer balances will look wrong until you '
                            'clear those customers too.',
                        onConfirm: () async {
                          await cubit.clearSelectedData(
                            orders: true,
                            payments: true,
                          );
                          counterSaleController().reset();
                        },
                        successMessage: 'Sales data cleared',
                      ),
                    ),
                    const SizedBox(height: 8),
                    _ClearDataRow(
                      busy: busy,
                      enabled: nBulks > 0,
                      title: 'Bulks',
                      subtitle:
                          nBulks == 0 ? 'Nothing to clear' : '$nBulks shipments',
                      icon: Icons.layers_outlined,
                      onDelete: () => _confirmDelete(
                        context,
                        title: 'Delete all bulks?',
                        body: 'Every bulk shipment record is removed.',
                        onConfirm: () => cubit.clearSelectedData(bulks: true),
                        successMessage: 'Bulks cleared',
                      ),
                    ),
                    const SizedBox(height: 8),
                    _ClearDataRow(
                      busy: busy,
                      enabled: !profileDefault,
                      title: 'Store profile',
                      subtitle: profileDefault
                          ? 'Already at defaults'
                          : '${profile.storeName} · ${profile.city.displayName}',
                      icon: Icons.storefront_outlined,
                      onDelete: () => _confirmDelete(
                        context,
                        title: 'Reset store profile?',
                        body:
                            'Profile fields go back to defaults. Your '
                            'theme choice is kept.',
                        onConfirm: () =>
                            cubit.clearSelectedData(resetProfile: true),
                        successMessage: 'Profile reset',
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        backgroundColor: scheme.errorContainer,
                        foregroundColor: scheme.onErrorContainer,
                      ),
                      onPressed: busy || storeEmpty
                          ? null
                          : () => _confirmDelete(
                                context,
                                title: 'Reset entire store?',
                                body:
                                    'Deletes products, customers, sales, '
                                    'bulks, and payments, and resets your '
                                    'profile. Theme is kept. Cannot be undone.',
                                destructive: true,
                                onConfirm: () async {
                                  await cubit.clearAllAppData();
                                  counterSaleController().reset();
                                },
                                successMessage: 'Store reset',
                              ),
                      icon: const Icon(Icons.delete_forever_outlined),
                      label: const Text('Reset entire store'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static bool _isDefaultProfile(StoreProfile profile) {
    const defaults = StoreProfile();
    return profile.managerName == defaults.managerName &&
        profile.storeName == defaults.storeName &&
        profile.city == defaults.city;
  }

  Future<void> _confirmDelete(
    BuildContext context, {
    required String title,
    required String body,
    required Future<void> Function() onConfirm,
    required String successMessage,
    bool destructive = false,
  }) async {
    final scheme = Theme.of(context).colorScheme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: scheme.error,
                    foregroundColor: scheme.onError,
                  )
                : null,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(destructive ? 'Reset' : 'Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;

    try {
      await onConfirm();
      if (!context.mounted) return;
      showStoreSnack(context, successMessage);
    } catch (e) {
      if (!context.mounted) return;
      showStoreSnack(context, 'Could not update data: $e', isError: true);
    }
  }
}

class _ClearDataRow extends StatelessWidget {
  const _ClearDataRow({
    required this.busy,
    required this.enabled,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onDelete,
  });

  final bool busy;
  final bool enabled;
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onDelete;

  bool get _interactive => enabled && !busy;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurface.withValues(alpha: enabled ? 1 : 0.38);
    final iconColor = enabled ? scheme.primary : muted;
    final child = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: muted,
                      ),
                ),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant.withValues(
                          alpha: enabled ? 1 : 0.55,
                        ),
                      ),
                ),
              ],
            ),
          ),
          if (_interactive)
            IconButton(
              tooltip: 'Delete $title',
              onPressed: onDelete,
              icon: Icon(
                Icons.delete_outline,
                color: scheme.onSurfaceVariant,
              ),
            )
          else
            const SizedBox(width: 48, height: 48),
        ],
      ),
    );

    if (!_interactive) {
      return child;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onDelete,
        borderRadius: BorderRadius.circular(14),
        child: child,
      ),
    );
  }
}