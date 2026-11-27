// Represents a food item stored in the SQLite database.
class FoodItem {
  final int? id;
  final String name;
  final int priceCents;

  const FoodItem({this.id, required this.name, required this.priceCents});

  // Converts the stored price from cents to dollars.
  double get price => priceCents / 100;

  // Converts a FoodItem object into a map for SQLite operations.
  Map<String, dynamic> toMap() {
    return {if (id != null) 'id': id, 'name': name, 'price_cents': priceCents};
  }

  // Creates a FoodItem object from a SQLite query result.
  factory FoodItem.fromMap(Map<String, dynamic> map) {
    return FoodItem(
      id: map['id'] as int,
      name: map['name'] as String,
      priceCents: map['price_cents'] as int,
    );
  }
}
