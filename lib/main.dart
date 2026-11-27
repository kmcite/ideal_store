import 'package:ideal_store/business/store_controller.dart';
import 'package:ideal_store/navigation/app_router.dart';
import 'package:ideal_store/ui/ideal_ui.dart';
import 'package:ideal_store/ui/theme/app_theme.dart';
import 'package:ideal_store/utils/core.dart';
import 'package:shared_database/shared_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SharedDatabase.open();
  await storeController().init();
  runApp(const StoreApplication());
}

class StoreApplication extends SignalConsumer {
  const StoreApplication({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = storeController();
    // Rebuilds MaterialApp when the profile (e.g. theme mode) changes.
    final themeMode = cubit.storeProfile.value.themeMode;
    return MaterialApp.router(
      title: 'Ideal Store',
      debugShowCheckedModeBanner: false,
      theme: idealStoreLightTheme(),
      darkTheme: idealStoreDarkTheme(),
      themeMode: themeMode,
      routerConfig: storeRouter(),
    );
  }
}
