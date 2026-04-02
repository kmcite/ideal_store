import 'package:ideal_store/features/home/destinations.dart';
import 'package:ideal_store/main.dart';
import 'package:manager_client/manager_client.dart';

class HomePage extends StatefulWidget {
  @override
  createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  /// LOCAL STATE
  int index = 3;
  Destinations get destination => Destinations.values[index];

  void onRandomProductAdded() {
    client.products.create(Product());
  }

  void onIndexChanged(int index) {
    setState(() => this.index = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: destination.page,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: onIndexChanged,
        destinations: [
          for (final page in Destinations.values)
            NavigationDestination(
              icon: Icon(page.icon),
              label: page.label,
            ),
        ],
      ),
    );
  }
}
