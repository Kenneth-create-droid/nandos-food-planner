import 'package:material_ui/material_ui.dart';

import '../database/database_helper.dart';
import '../models/food_item.dart';
import '../widgets/food_item_dialog.dart';

// Displays and manages food items stored in SQLite.
class MenuScreen extends StatefulWidget {
  // Notifies the parent screen when the menu changes.
  final VoidCallback? onMenuChanged;

  const MenuScreen({super.key, this.onMenuChanged});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  late Future<List<FoodItem>> _foodItems;

  // Prevents simultaneous database modifications.
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();

    // Retrieves all available food items.
    _foodItems = DatabaseHelper.instance.getFoodItems();
  }

  // Reloads food items from SQLite.
  Future<void> _refreshMenu() async {
    final future = DatabaseHelper.instance.getFoodItems();

    setState(() {
      _foodItems = future;
    });

    try {
      await future;
    } catch (_) {
      // FutureBuilder displays database retrieval errors.
    }
  }

  // Displays feedback after a database operation.
  void _showMessage(String message, {bool success = false}) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? Colors.green : Colors.red,
      ),
    );
  }

  // CREATE: Opens the dialog and inserts a new food item.
  Future<void> _addFoodItem() async {
    if (_isProcessing) return;

    final item = await showDialog<FoodItem>(
      context: context,
      builder: (context) => const FoodItemDialog(),
    );

    if (item == null || !mounted) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      await DatabaseHelper.instance.addFoodItem(item);

      if (!mounted) return;

      // Refreshes other screens that depend on menu data.
      widget.onMenuChanged?.call();

      await _refreshMenu();

      if (!mounted) return;

      _showMessage('${item.name} added successfully.', success: true);
    } catch (error) {
      if (!mounted) return;

      _showMessage('Unable to add food item: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  // UPDATE: Opens the dialog with existing food information.
  Future<void> _editFoodItem(FoodItem item) async {
    if (_isProcessing) return;

    final updatedItem = await showDialog<FoodItem>(
      context: context,
      builder: (context) => FoodItemDialog(item: item),
    );

    if (updatedItem == null || !mounted) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      final affectedRows = await DatabaseHelper.instance.updateFoodItem(
        updatedItem,
      );

      if (!mounted) return;

      if (affectedRows == 0) {
        _showMessage('Food item was not found.');
        return;
      }

      widget.onMenuChanged?.call();

      await _refreshMenu();

      if (!mounted) return;

      _showMessage('${updatedItem.name} updated successfully.', success: true);
    } catch (error) {
      if (!mounted) return;

      _showMessage('Unable to update food item: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  // DELETE: Requests confirmation before removing an item.
  Future<void> _deleteFoodItem(FoodItem item) async {
    if (_isProcessing || item.id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Food Item'),
          content: Text(
            'Are you sure you want to delete '
            '${item.name}?\n\n'
            'Previously saved orders will not be affected.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop(true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFC8102E),
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      final affectedRows = await DatabaseHelper.instance.deleteFoodItem(
        item.id!,
      );

      if (!mounted) return;

      if (affectedRows == 0) {
        _showMessage('Food item was not found.');
        return;
      }

      widget.onMenuChanged?.call();

      await _refreshMenu();

      if (!mounted) return;

      _showMessage('${item.name} deleted successfully.', success: true);
    } catch (error) {
      if (!mounted) return;

      _showMessage('Unable to delete food item: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Displays the menu heading and Add Item button.
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Our Menu',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  // Opens the food creation dialog.
                  ElevatedButton.icon(
                    onPressed: _isProcessing ? null : _addFoodItem,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFC8102E),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text('Add Item'),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              const Text('Manage your restaurant food items.'),
            ],
          ),
        ),

        // Indicates that a database modification is active.
        if (_isProcessing) const LinearProgressIndicator(),

        // READ: Displays food items retrieved from SQLite.
        Expanded(
          child: FutureBuilder<List<FoodItem>>(
            future: _foodItems,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Unable to load food items.'),
                      TextButton(
                        onPressed: _refreshMenu,
                        child: const Text('Try Again'),
                      ),
                    ],
                  ),
                );
              }

              final items = snapshot.data ?? [];

              // Handles an empty food menu.
              if (items.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.restaurant_menu,
                        size: 70,
                        color: Color(0xFFC8102E),
                      ),

                      const SizedBox(height: 16),

                      const Text('No food items available.'),

                      TextButton(
                        onPressed: _isProcessing ? null : _addFoodItem,
                        child: const Text('Add a Food Item'),
                      ),
                    ],
                  ),
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Displays the total number of food items.
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Text(
                      '${items.length} food items available',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),

                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: _refreshMenu,
                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(12),
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item = items[index];

                          return Card(
                            color: Colors.white,
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),

                              leading: const CircleAvatar(
                                backgroundColor: Color(0xFFFFE4E8),
                                child: Icon(
                                  Icons.restaurant,
                                  color: Color(0xFFC8102E),
                                ),
                              ),

                              // Displays the food item's name.
                              title: Text(
                                item.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              // Displays the food item's price.
                              subtitle: Text(
                                '\$${item.price.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  color: Color(0xFFC8102E),
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),

                              // Provides editing and deletion.
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'Edit Food Item',
                                    onPressed: _isProcessing
                                        ? null
                                        : () => _editFoodItem(item),
                                    icon: const Icon(Icons.edit_outlined),
                                  ),

                                  IconButton(
                                    tooltip: 'Delete Food Item',
                                    onPressed: _isProcessing
                                        ? null
                                        : () => _deleteFoodItem(item),
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: Color(0xFFC8102E),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
