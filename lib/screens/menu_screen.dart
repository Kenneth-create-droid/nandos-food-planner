import 'package:material_ui/material_ui.dart';

import '../database/database_helper.dart';
import '../models/food_item.dart';

// Displays food items retrieved from the local SQLite database.
class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  late Future<List<FoodItem>> _foodItems;

  @override
  void initState() {
    super.initState();

    // Loads the menu when the screen is initialized.
    _foodItems = DatabaseHelper.instance.getFoodItems();
  }

  // Reloads food items from the database.
  Future<void> _refreshMenu() async {
    final future = DatabaseHelper.instance.getFoodItems();

    setState(() {
      _foodItems = future;
    });

    try {
      await future;
    } catch (_) {
      // FutureBuilder displays the database error.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Displays the menu heading and description.
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 20, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Our Menu',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 6),
              Text(
                'Explore our PERi-PERi favourites',
                style: TextStyle(fontSize: 15),
              ),
            ],
          ),
        ),

        // Handles asynchronous database query results.
        Expanded(
          child: FutureBuilder<List<FoodItem>>(
            future: _foodItems,
            builder: (context, snapshot) {
              // Displays a loading indicator during retrieval.
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              // Displays an error message if retrieval fails.
              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Unable to load food items.'),
                      TextButton(
                        onPressed: _refreshMenu,
                        child: const Text('Try again'),
                      ),
                    ],
                  ),
                );
              }

              final items = snapshot.data ?? [];

              // Handles an empty database.
              if (items.isEmpty) {
                return const Center(child: Text('No food items available.'));
              }

              // Allows the user to refresh the menu by swiping down.
              return RefreshIndicator(
                onRefresh: _refreshMenu,
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(12),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];

                    // Displays each food item's name and price.
                    return Card(
                      color: Colors.white,
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(12),
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFFFFE4E8),
                          child: Icon(
                            Icons.restaurant,
                            color: Color(0xFFC8102E),
                          ),
                        ),
                        title: Text(
                          item.name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '\$${item.price.toStringAsFixed(2)}',
                          style: const TextStyle(
                            color: Color(0xFFC8102E),
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
