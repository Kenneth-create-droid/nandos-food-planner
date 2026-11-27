import 'package:material_ui/material_ui.dart';

import '../database/database_helper.dart';
import '../models/food_item.dart';
import '../models/order_plan.dart';

// Allows users to create and save daily meal plans
// without exceeding their specified budget.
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

  // Prevents simultaneous order-saving operations.
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    // Retrieves available food items from the database.
    _foodItems = DatabaseHelper.instance.getFoodItems();
  }

  // Converts the entered budget into integer cents.
  int get _budgetCents {
    final value = double.tryParse(_budgetController.text.trim());

    if (value == null || !value.isFinite || value <= 0 || value > 1000000) {
      return 0;
    }

    return (value * 100).round();
  }

  // Calculates the total cost using integer arithmetic.
  int get _totalCents {
    int total = 0;

    for (final entry in _selectedItems.entries) {
      total += entry.key.priceCents * entry.value;
    }

    return total;
  }

  // Calculates the remaining daily budget.
  int get _remainingCents => _budgetCents - _totalCents;

  // Formats monetary values using two decimal places.
  String _formatMoney(int cents) {
    return '\$${(cents / 100).toStringAsFixed(2)}';
  }

  // Formats dates consistently for display and SQLite storage.
  String get _formattedDate {
    return '${_selectedDate.year}-'
        '${_selectedDate.month.toString().padLeft(2, '0')}-'
        '${_selectedDate.day.toString().padLeft(2, '0')}';
  }

  // Displays feedback messages to the user.
  void _showMessage(String message, {bool success = false}) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? Colors.green : Colors.red,
      ),
    );
  }

  // Opens the calendar for selecting an order date.
  Future<void> _selectDate() async {
    if (_isSaving) return;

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

  // Adds one unit of a food item without exceeding the budget.
  void _addItem(FoodItem item) {
    if (_isSaving) return;

    if (_budgetCents <= 0) {
      _showMessage('Please enter a valid daily budget.');
      return;
    }

    // Prevents the total cost from exceeding the daily budget.
    if (_totalCents + item.priceCents > _budgetCents) {
      _showMessage('Adding this item exceeds your budget.');
      return;
    }

    setState(() {
      _selectedItems[item] = (_selectedItems[item] ?? 0) + 1;
    });
  }

  // Removes one unit of a selected food item.
  void _removeItem(FoodItem item) {
    if (_isSaving) return;

    final quantity = _selectedItems[item] ?? 0;

    setState(() {
      if (quantity <= 1) {
        _selectedItems.remove(item);
      } else {
        _selectedItems[item] = quantity - 1;
      }
    });
  }

  // Validates and permanently saves the daily meal plan.
  Future<void> _saveOrderPlan() async {
    if (_isSaving) return;

    // Ensures that the daily budget is valid.
    if (_budgetCents <= 0) {
      _showMessage('Please enter a valid daily budget.');
      return;
    }

    // Prevents saving an empty meal plan.
    if (_selectedItems.isEmpty) {
      _showMessage('Please select at least one food item.');
      return;
    }

    // Prevents saving an order that exceeds the budget.
    if (_totalCents > _budgetCents) {
      _showMessage('Your order exceeds the daily budget.');
      return;
    }

    final date = _formattedDate;

    // Creates an order plan containing the selected date,
    // target budget, total cost, food items and quantities.
    final plan = OrderPlan(
      date: date,
      targetCostCents: _budgetCents,
      totalCostCents: _totalCents,
      items: Map<FoodItem, int>.from(_selectedItems),
    );

    // Dismisses the keyboard before saving.
    FocusScope.of(context).unfocus();

    setState(() {
      _isSaving = true;
    });

    try {
      // Checks whether an order already exists for this date.
      final exists = await DatabaseHelper.instance.orderExistsForDate(date);

      if (!mounted) return;

      // Only one order plan is allowed per date.
      if (exists) {
        _showMessage('An order plan already exists for this date.');
        return;
      }

      // Saves the order and its food items using a transaction.
      final orderId = await DatabaseHelper.instance.saveOrderPlan(plan);

      if (!mounted) return;

      // Displays confirmation after successful database insertion.
      _showMessage(
        'Order #$orderId saved successfully for $date!',
        success: true,
      );

      // Clears selected food items after successful saving.
      setState(() {
        _selectedItems.clear();
      });
    } catch (error) {
      if (!mounted) return;

      // Displays an error if the database operation fails.
      _showMessage('Unable to save order: $error');
    } finally {
      // Restores the interface after the save operation.
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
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
        // Displays the date, budget and spending summary.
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
                onPressed: _isSaving ? null : _selectDate,
                icon: const Icon(Icons.calendar_today),
                label: Text(_formattedDate),
              ),

              const SizedBox(height: 12),

              // Allows the user to enter a daily spending limit.
              TextField(
                controller: _budgetController,
                enabled: !_isSaving,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Daily Budget',
                  prefixText: '\$ ',
                  border: OutlineInputBorder(),
                ),

                // Updates the spending summary immediately.
                onChanged: (_) {
                  setState(() {});
                },
              ),

              const SizedBox(height: 16),

              // Displays the total cost and remaining budget.
              Card(
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Displays the total cost.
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

                      // Displays the remaining daily budget.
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

              // Displays a warning if the budget is exceeded.
              if (_remainingCents < 0)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'Your selected meals exceed the budget.',
                    style: TextStyle(color: Colors.red),
                  ),
                ),
            ],
          ),
        ),

        // Retrieves and displays available food items.
        Expanded(
          child: FutureBuilder<List<FoodItem>>(
            future: _foodItems,
            builder: (context, snapshot) {
              // Displays a loading indicator during retrieval.
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              // Handles database retrieval errors.
              if (snapshot.hasError) {
                return const Center(child: Text('Unable to load food items.'));
              }

              final items = snapshot.data ?? [];

              // Handles an empty food menu.
              if (items.isEmpty) {
                return const Center(child: Text('No food items available.'));
              }

              // Displays food items in a scrollable list.
              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];

                  // Retrieves the currently selected quantity.
                  final quantity = _selectedItems[item] ?? 0;

                  return Card(
                    color: Colors.white,
                    child: ListTile(
                      title: Text(item.name),
                      subtitle: Text(_formatMoney(item.priceCents)),

                      // Provides controls for changing quantities.
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Decreases the selected quantity.
                          IconButton(
                            onPressed: quantity > 0 && !_isSaving
                                ? () => _removeItem(item)
                                : null,
                            icon: const Icon(Icons.remove_circle_outline),
                          ),

                          // Displays the current quantity.
                          Text(
                            '$quantity',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),

                          // Increases the selected quantity.
                          IconButton(
                            onPressed: _isSaving ? null : () => _addItem(item),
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

        // Displays the button for saving the daily meal plan.
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _isSaving ? null : _saveOrderPlan,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFC8102E),
                foregroundColor: Colors.white,
              ),

              // Displays a loading indicator while saving.
              icon: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),

              label: Text(
                _isSaving ? 'Saving...' : 'Save Order Plan',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
