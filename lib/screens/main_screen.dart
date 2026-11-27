import 'package:material_ui/material_ui.dart';

import 'home_screen.dart';
import 'menu_screen.dart';
import 'orders_screen.dart';

// Manages the application's main navigation.
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  // Stores the index of the currently selected navigation tab.
  int _selectedIndex = 0;

  // Defines the available application screens.
  final List<Widget> _screens = const [
    HomeScreen(),
    MenuScreen(),
    OrdersScreen(),
  ];

  // Updates the selected screen when a navigation tab is pressed.
  void _onDestinationSelected(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Nando's Food Planner")),

      // Displays the currently selected screen.
      body: SafeArea(child: _screens[_selectedIndex]),

      // Provides navigation between the main application features.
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
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Orders',
          ),
        ],
      ),
    );
  }
}
