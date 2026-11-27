import 'package:material_ui/material_ui.dart';

import '../database/database_helper.dart';
import '../models/food_item.dart';
import '../models/order_plan.dart';

// Allows users to modify an existing daily meal plan.
class EditOrderScreen extends StatefulWidget {
  final OrderPlan order;

  const EditOrderScreen({super.key, required this.order});

  @override
  State<EditOrderScreen> createState() => _EditOrderScreenState();
}

class _EditOrderScreenState extends State<EditOrderScreen> {
  late TextEditingController _budgetController;
  late DateTime _selectedDate;

  // Stores available food items and historical selections.
  late Future<List<FoodItem>> _foodItems;

  // Stores the quantities selected for the edited order.
  final Map<FoodItem, int> _selectedItems = {};

  // Prevents simultaneous database updates.
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    // Prepopulates the original order information.
    _budgetController = TextEditingController(
      text: widget.order.targetCost.toStringAsFixed(2),
    );

    _selectedDate = DateTime.parse(widget.order.date);

    _selectedItems.addAll(widget.order.items);

    _foodItems = _loadFoodItems();
  }

  // Combines current menu items with historical order items.
  Future<List<FoodItem>> _loadFoodItems() async {
    final currentItems = await DatabaseHelper.instance.getFoodItems();

    final availableItems = <FoodItem>[..._selectedItems.keys];

    for (final item in currentItems) {
      // Avoids duplicate entries when the name and price
      // have not changed since the order was created.
      final alreadyIncluded = availableItems.any(
        (existing) =>
            existing.id == item.id &&
            existing.name == item.name &&
            existing.priceCents == item.priceCents,
      );

      if (!alreadyIncluded) {
        availableItems.add(item);
      }
    }

    availableItems.sort((a, b) => a.name.compareTo(b.name));

    return availableItems;
  }

  // Converts the entered budget into integer cents.
  int get _budgetCents {
    final value = double.tryParse(_budgetController.text.trim());

    if (value == null || !value.isFinite || value <= 0 || value > 1000000) {
      return 0;
    }

    return (value * 100).round();
  }

  // Calculates the total cost of the edited order.
  int get _totalCents {
    int total = 0;

    for (final entry in _selectedItems.entries) {
      total += entry.key.priceCents * entry.value;
    }

    return total;
  }

  // Calculates the remaining budget.
  int get _remainingCents => _budgetCents - _totalCents;

  // Formats monetary values.
  String _formatMoney(int cents) {
    return '\$${(cents / 100).toStringAsFixed(2)}';
  }

  // Formats the selected date for SQLite storage.
  String get _formattedDate {
    return '${_selectedDate.year}-'
        '${_selectedDate.month.toString().padLeft(2, '0')}-'
        '${_selectedDate.day.toString().padLeft(2, '0')}';
  }

  // Displays validation and database feedback.
  void _showMessage(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  // Opens the calendar to modify the order date.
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

  // Adds one unit without exceeding the daily budget.
  void _addItem(FoodItem item) {
    if (_isSaving) return;

    if (_budgetCents <= 0) {
      _showMessage('Please enter a valid daily budget.');
      return;
    }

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

  // Validates and saves modifications to the existing order.
  Future<void> _saveChanges() async {
    if (_isSaving) return;

    if (_budgetCents <= 0) {
      _showMessage('Please enter a valid daily budget.');
      return;
    }

    if (_selectedItems.isEmpty) {
      _showMessage('Select at least one food item.');
      return;
    }

    if (_totalCents > _budgetCents) {
      _showMessage('Your order exceeds the daily budget.');
      return;
    }

    // Retains the original order ID during the update.
    final updatedOrder = OrderPlan(
      id: widget.order.id,
      date: _formattedDate,
      targetCostCents: _budgetCents,
      totalCostCents: _totalCents,
      items: Map<FoodItem, int>.from(_selectedItems),
    );

    FocusScope.of(context).unfocus();

    setState(() {
      _isSaving = true;
    });

    try {
      // Permanently updates the order using SQLite.
      await DatabaseHelper.instance.updateOrderPlan(updatedOrder);

      if (!mounted) return;

      // Returns true to notify the Orders screen.
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;

      _showMessage('Unable to update order: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _budgetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Order Plan')),

      body: SafeArea(
        child: Column(
          children: [
            // Displays editable order information.
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Modify Your Meal Plan',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 12),

                  // Allows modification of the order date.
                  OutlinedButton.icon(
                    onPressed: _isSaving ? null : _selectDate,
                    icon: const Icon(Icons.calendar_today),
                    label: Text(_formattedDate),
                  ),

                  const SizedBox(height: 12),

                  // Allows modification of the target budget.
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
                    onChanged: (_) {
                      setState(() {});
                    },
                  ),

                  const SizedBox(height: 12),

                  // Displays updated financial information.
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

                  if (_remainingCents < 0)
                    const Text(
                      'Your selected meals exceed the budget.',
                      style: TextStyle(color: Colors.red),
                    ),
                ],
              ),
            ),

            // Displays current and historical food items.
            Expanded(
              child: FutureBuilder<List<FoodItem>>(
                future: _foodItems,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return const Center(
                      child: Text('Unable to load food items.'),
                    );
                  }

                  final items = snapshot.data ?? [];

                  if (items.isEmpty) {
                    return const Center(
                      child: Text('No food items available.'),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final quantity = _selectedItems[item] ?? 0;

                      return Card(
                        color: Colors.white,
                        child: ListTile(
                          title: Text(item.name),
                          subtitle: Text(_formatMoney(item.priceCents)),

                          // Provides quantity adjustment controls.
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                onPressed: quantity > 0 && !_isSaving
                                    ? () => _removeItem(item)
                                    : null,
                                icon: const Icon(Icons.remove_circle_outline),
                              ),

                              Text(
                                '$quantity',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              IconButton(
                                onPressed: _isSaving
                                    ? null
                                    : () => _addItem(item),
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

            // Permanently saves modifications.
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _saveChanges,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFC8102E),
                    foregroundColor: Colors.white,
                  ),
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save),
                  label: Text(
                    _isSaving ? 'Saving...' : 'Save Changes',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
