import 'package:material_ui/material_ui.dart';

import '../models/food_item.dart';

// Reusable dialog for creating and editing food items.
class FoodItemDialog extends StatefulWidget {
  final FoodItem? item;

  const FoodItemDialog({super.key, this.item});

  @override
  State<FoodItemDialog> createState() => _FoodItemDialogState();
}

class _FoodItemDialogState extends State<FoodItemDialog> {
  // Controls the form validation.
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _priceController;

  // Determines whether an existing food item is being edited.
  bool get _isEditing => widget.item != null;

  @override
  void initState() {
    super.initState();

    // Prepopulates fields when editing an existing item.
    _nameController = TextEditingController(text: widget.item?.name ?? '');

    _priceController = TextEditingController(
      text: widget.item?.price.toStringAsFixed(2) ?? '',
    );
  }

  // Converts a valid decimal price into integer cents.
  int? _parsePrice(String input) {
    final text = input.trim();

    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text)) {
      return null;
    }

    final parts = text.split('.');
    final dollars = int.tryParse(parts[0]);

    if (dollars == null || dollars > 1000000) {
      return null;
    }

    final cents = parts.length == 2 ? int.parse(parts[1].padRight(2, '0')) : 0;

    final total = dollars * 100 + cents;

    return total > 0 ? total : null;
  }

  // Validates the form and returns the completed food item.
  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final item = FoodItem(
      id: widget.item?.id,
      name: _nameController.text.trim(),
      priceCents: _parsePrice(_priceController.text)!,
    );

    // Returns the food item to the Menu screen.
    Navigator.of(context).pop(item);
  }

  // Releases text controllers when the dialog is closed.
  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEditing ? 'Edit Food Item' : 'Add Food Item'),

      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Accepts the food item's name.
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Food Name',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.restaurant),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a food name.';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 16),

              // Accepts the food item's price.
              TextFormField(
                controller: _priceController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Price',
                  prefixText: '\$ ',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (_parsePrice(value ?? '') == null) {
                    return 'Enter a valid positive price.';
                  }

                  return null;
                },
              ),
            ],
          ),
        ),
      ),

      actions: [
        // Closes the dialog without making changes.
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),

        // Returns the validated food item.
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFC8102E),
            foregroundColor: Colors.white,
          ),
          child: Text(_isEditing ? 'Save Changes' : 'Add Item'),
        ),
      ],
    );
  }
}
