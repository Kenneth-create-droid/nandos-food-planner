import 'package:material_ui/material_ui.dart';

import '../database/database_helper.dart';
import '../models/food_item.dart';

// Allows users to plan meals within a specified daily budget.
class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key});

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  // Controls the daily budget input field.
  final TextEditingController _budgetController = TextEditingController(
    text: '30.00',
  );

  // Stores the selected date for the meal plan.
  DateTime _selectedDate = DateTime.now();

  // Stores food items retrieved from SQLite.
  late Future<List<FoodItem>> _foodItems;

  // Stores selected food items and their quantities.
  final Map<FoodItem, int> _selectedItems = {};

  @override
  void initState() {
    super.initState();

    // Retrieves available food items from the database.
    _foodItems = DatabaseHelper.instance.getFoodItems();
  }

  // Converts the budget into cents to avoid rounding errors.
  int get _budgetCents {
    final value = double.tryParse(_budgetController.text);

    if (value == null || !value.isFinite || value < 0) {
      return 0;
    }

    return (value * 100).round();
  }

  // Calculates the total cost of all selected food items.
  int get _totalCents {
    int total = 0;

    for (final entry in _selectedItems.entries) {
      total += (entry.key.price * 100).round() * entry.value;
    }

    return total;
  }

  // Calculates the amount of money remaining.
  int get _remainingCents => _budgetCents - _totalCents;

  // Formats monetary values using two decimal places.
  String _formatMoney(int cents) {
    return '\$${(cents / 100).toStringAsFixed(2)}';
  }

  // Opens the calendar and allows the user to select a date.
  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (date != null && mounted) {
      setState(() {
        _selectedDate = date;
      });
    }
  }

  // Adds a food item without exceeding the daily budget.
  void _addItem(FoodItem item) {
    final priceCents = (item.price * 100).round();

    // Prevents the user from exceeding the budget.
    if (_totalCents + priceCents > _budgetCents) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Adding this item exceeds your budget.')),
      );

      return;
    }

    // Increases the selected item's quantity.
    setState(() {
      _selectedItems[item] = (_selectedItems[item] ?? 0) + 1;
    });
  }

  // Removes one unit of the selected food item.
  void _removeItem(FoodItem item) {
    final quantity = _selectedItems[item] ?? 0;

    setState(() {
      if (quantity <= 1) {
        _selectedItems.remove(item);
      } else {
        _selectedItems[item] = quantity - 1;
      }
    });
  }

  // Releases the text controller when the screen is destroyed.
  @override
  void dispose() {
    _budgetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Plan Your Meal',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 16),

              // Displays the selected date and calendar button.
              OutlinedButton.icon(
                onPressed: _selectDate,
                icon: const Icon(Icons.calendar_today),
                label: Text(
                  '${_selectedDate.year}-'
                  '${_selectedDate.month.toString().padLeft(2, '0')}-'
                  '${_selectedDate.day.toString().padLeft(2, '0')}',
                ),
              ),

              const SizedBox(height: 12),

              // Allows the user to enter a daily spending limit.
              TextField(
                controller: _budgetController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Daily Budget',
                  prefixText: '\$ ',
                  border: OutlineInputBorder(),
                ),

                // Recalculates the remaining budget immediately.
                onChanged: (_) {
                  setState(() {});
                },
              ),

              const SizedBox(height: 16),

              // Displays the current spending summary.
              Card(
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Total Cost'),
                          Text(
                            _formatMoney(_totalCents),
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('Remaining'),
                          Text(
                            _formatMoney(_remainingCents),
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: _remainingCents < 0
                                  ? Colors.red
                                  : Colors.green,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Warns users if they reduce their budget below
              // the cost of their existing food selections.
              if (_remainingCents < 0)
                const Text(
                  'Your selected meals exceed the budget.',
                  style: TextStyle(color: Colors.red),
                ),
            ],
          ),
        ),

        // Retrieves and displays available food items.
        Expanded(
          child: FutureBuilder<List<FoodItem>>(
            future: _foodItems,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return const Center(child: Text('Unable to load food items.'));
              }

              final items = snapshot.data ?? [];

              if (items.isEmpty) {
                return const Center(child: Text('No food items available.'));
              }

              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];

                  // Retrieves the item's selected quantity.
                  final quantity = _selectedItems[item] ?? 0;

                  return Card(
                    color: Colors.white,
                    child: ListTile(
                      title: Text(item.name),
                      subtitle: Text('\$${item.price.toStringAsFixed(2)}'),

                      // Provides quantity adjustment controls.
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            onPressed: quantity > 0
                                ? () => _removeItem(item)
                                : null,
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                          Text(
                            '$quantity',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          IconButton(
                            onPressed: () => _addItem(item),
                            icon: const Icon(
                              Icons.add_circle,
                              color: Color(0xFFC8102E),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
