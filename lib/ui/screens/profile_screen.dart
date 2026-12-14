import 'package:ideal_store/navigation/app_router.dart';
import 'package:ideal_store/ui/ideal_ui.dart';
import 'package:ideal_store/utils/core.dart';

import '../../business/store_controller.dart';
import '../../data/models.dart';
import '../components/section_header.dart';
import '../components/store_scaffold.dart';
import '../components/store_snackbar.dart';
import '../glass/glass_ui.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _manager;
  late final TextEditingController _store;

  @override
  void initState() {
    super.initState();
    _manager = TextEditingController();
    _store = TextEditingController();
  }

  @override
  void dispose() {
    _manager.dispose();
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = storeController();
    return SignalConsumer.builder(
      builder: (context) {
        final profile = cubit.storeProfile.value;
        if (_manager.text.isEmpty) {
          _manager.text = profile.managerName;
          _store.text = profile.storeName;
        }

        return StoreScaffold(
          title: 'Profile',
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              GlassPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SectionHeader(
                      title: 'Store identity',
                      subtitle: 'Shown on receipts and the desk header',
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _manager,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Manager name',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                      onSubmitted: cubit.updateManagerName,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _store,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Store name',
                        prefixIcon: Icon(Icons.storefront_outlined),
                      ),
                      onSubmitted: cubit.updateStoreName,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<StoreCity>(
                      decoration: const InputDecoration(
                        labelText: 'City',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                      initialValue: profile.city,
                      items: [
                        for (final c in StoreCity.values)
                          DropdownMenuItem(
                            value: c,
                            child: Text(c.displayName),
                          ),
                      ],
                      onChanged: (c) {
                        if (c != null) cubit.updateStoreCity(c);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () {
                  cubit.updateManagerName(_manager.text);
                  cubit.updateStoreName(_store.text);
                  showStoreSnack(context, 'Profile saved');
                  storeRouter().pop();
                },
                icon: const Icon(Icons.check),
                label: const Text('Save profile'),
              ),
            ],
          ),
        );
      },
    );
  }
}