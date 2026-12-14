import 'package:ideal_store/ui/ideal_ui.dart';
import 'package:ideal_store/utils/core.dart';

import '../../business/counter_sale_controller.dart';
import '../../business/store_controller.dart';
import '../../data/models.dart';
import '../components/section_header.dart';
import '../components/store_scaffold.dart';
import '../components/store_snackbar.dart';
import '../glass/glass_ui.dart';

class SettingsScreen extends SignalConsumer {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = storeController();
    return SignalConsumer.builder(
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
                      title: 'Reset & clear data',
                      subtitle: 'Single-tap actions — other apps are untouched',
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: busy || (nOrders + nPayments == 0)
                          ? null
                          : () => _confirmDelete(
                                context,
                                title: 'Clear sales & payments?',
                                body:
                                    'Removes $nOrders sales and $nPayments payments. '
                                    'Products and customers stay.',
                                onConfirm: () async {
                                  await cubit.clearSelectedData(
                                    orders: true,
                                    payments: true,
                                  );
                                  counterSaleController().reset();
                                },
                                successMessage: 'Sales & payments cleared',
                              ),
                      icon: const Icon(Icons.receipt_long_outlined),
                      label: const Text('Clear sales & payments'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: busy || profileDefault
                          ? null
                          : () => _confirmDelete(
                                context,
                                title: 'Reset store profile?',
                                body:
                                    'Resets manager name, store name, and city '
                                    'to defaults. Theme is kept.',
                                onConfirm: () =>
                                    cubit.clearSelectedData(resetProfile: true),
                                successMessage: 'Profile reset',
                              ),
                      icon: const Icon(Icons.storefront_outlined),
                      label: const Text('Reset store profile'),
                    ),
                    const SizedBox(height: 12),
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
                                    'Deletes products ($nProducts), customers '
                                    '($nCustomers), sales ($nOrders), bulks '
                                    '($nBulks), and payments ($nPayments), and '
                                    'resets your profile. Theme is kept.',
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