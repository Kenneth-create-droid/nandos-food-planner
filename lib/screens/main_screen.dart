import 'package:material_ui/material_ui.dart';

import 'home_screen.dart';
import 'menu_screen.dart';
import 'planner_screen.dart';
import 'orders_screen.dart';

// Manages navigation between the application's main screens.
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  // Stores the currently selected navigation tab.
  int _selectedIndex = 0;

  // Defines all available application screens.
  final List<Widget> _screens = const [
    HomeScreen(),
    MenuScreen(),
    PlannerScreen(),
    OrdersScreen(),
  ];

  // Updates the selected navigation destination.
  void _onDestinationSelected(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Nando's Food Planner")),

      // IndexedStack preserves the state of each screen.
      // Food selections remain available when switching tabs.
      body: SafeArea(
        child: IndexedStack(index: _selectedIndex, children: _screens),
      ),

      // Provides navigation between the four main features.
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
