import 'package:material_ui/material_ui.dart';

import 'home_screen.dart';
import 'menu_screen.dart';
import 'planner_screen.dart';
import 'orders_screen.dart';

// Manages navigation and synchronization between screens.
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  // Stores the currently selected navigation tab.
  int _selectedIndex = 0;

  // Refreshes saved orders when opening the Orders tab.
  int _ordersRefreshKey = 0;

  // Refreshes the Planner when food items are modified.
  int _plannerRefreshKey = 0;

  // Updates the selected navigation destination.
  void _onDestinationSelected(int index) {
    setState(() {
      _selectedIndex = index;

      if (index == 3) {
        _ordersRefreshKey++;
      }
    });
  }

  // Notifies the Planner that its menu data has changed.
  void _onMenuChanged() {
    setState(() {
      _plannerRefreshKey++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Nando's Food Planner")),

      // Preserves screen state during normal navigation.
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            const HomeScreen(),

            // Receives notifications after menu modifications.
            MenuScreen(onMenuChanged: _onMenuChanged),

            // Reloads food items when the menu changes.
            PlannerScreen(key: ValueKey(_plannerRefreshKey)),

            // Reloads saved orders when the Orders tab opens.
            OrdersScreen(key: ValueKey(_ordersRefreshKey)),
          ],
        ),
      ),

      // Provides navigation between the four main screens.
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onDestinationSelected,
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFFFD6DD),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),

          NavigationDestination(
            icon: Icon(Icons.restaurant_menu),
            label: 'Menu',
          ),

          NavigationDestination(
            icon: Icon(Icons.calendar_month),
            label: 'Planner',
          ),

          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Orders',
          ),
        ],
      ),
    );
  }
}
