import 'food_item.dart';

// Represents a daily meal plan and its selected food items.
class OrderPlan {
  final int? id;
  final String date;
  final int targetCostCents;
  final int totalCostCents;
  final Map<FoodItem, int> items;

  const OrderPlan({
    this.id,
    required this.date,
    required this.targetCostCents,
    required this.totalCostCents,
    required this.items,
  });

  // Converts monetary values from cents into dollars.
  double get targetCost => targetCostCents / 100;

  double get totalCost => totalCostCents / 100;

  // Calculates the remaining daily budget.
  double get remainingBudget => (targetCostCents - totalCostCents) / 100;

  // Converts the order plan into a database-compatible map.
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'date': date,
      'target_cost_cents': targetCostCents,
      'total_cost_cents': totalCostCents,
    };
  }
}
