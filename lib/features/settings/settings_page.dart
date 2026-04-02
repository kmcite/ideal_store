import 'package:ideal_store/main.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  // late AuthenticationRepository authenticationRepository = depend();
  // late SettingsRepository settingsRepository = depend();

  // bool get dark => settingsRepository.dark;

  // void onDarkChanged(bool value) => settingsRepository.toggleDark();
  void onUnauthenticated() {
    // authenticationRepository.unauthenticate();
    // navigator.toReplacement(AuthenticationPage());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Settings'),
      ),
      body: Column(
        children: [
          // FTile(
          //   title: Text('Darkness'),
          //   suffix: Icon(dark ? Icons.dark_mode : Icons.light_mode),
          //   onPress: () => onDarkChanged(dark),
          // ),
          ListTile(
            title: Text('Logout'),
            trailing: Icon(Icons.logout),
            onTap: onUnauthenticated,
          ),
        ],
        // label: Text('Configuration'),
        // description: Text('Configure darkness and logout'),
      ),
    );
  }
}
