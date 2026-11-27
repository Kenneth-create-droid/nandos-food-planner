import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../models/order_plan.dart';

import '../models/food_item.dart';

// Manages the application's local SQLite database.
class DatabaseHelper {
  // Singleton instance shared throughout the application.
  static final DatabaseHelper instance = DatabaseHelper._();

  DatabaseHelper._();

  Database? _database;

  // Returns the existing database or initializes it when needed.
  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _initializeDatabase();
    return _database!;
  }

  // Opens the database file in the application's database directory.
  Future<Database> _initializeDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, 'nandos_planner.db');

    return await openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        // Enables enforcement of foreign key relationships.
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDatabase,
    );
  }

  // Creates the database tables during the first initialization.
  Future<void> _createDatabase(Database db, int version) async {
    await db.execute('''
      CREATE TABLE food_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        price_cents INTEGER NOT NULL CHECK(price_cents > 0)
      )
    ''');

    await db.execute('''
      CREATE TABLE order_plans (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL UNIQUE,
        target_cost_cents INTEGER NOT NULL
          CHECK(target_cost_cents > 0),
        total_cost_cents INTEGER NOT NULL
          CHECK(total_cost_cents >= 0),
        CHECK(total_cost_cents <= target_cost_cents)
      )
    ''');

    await db.execute('''
      CREATE TABLE order_plan_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_plan_id INTEGER NOT NULL,
        food_item_id INTEGER,
        item_name TEXT NOT NULL,
        price_cents INTEGER NOT NULL CHECK(price_cents > 0),
        quantity INTEGER NOT NULL DEFAULT 1
          CHECK(quantity > 0),

        FOREIGN KEY (order_plan_id)
          REFERENCES order_plans(id)
          ON DELETE CASCADE,

        FOREIGN KEY (food_item_id)
          REFERENCES food_items(id)
          ON DELETE SET NULL
      )
    ''');

    // Populates the menu when the database is first created.
    await _seedFoodItems(db);
  }

  // Inserts 20 default restaurant-inspired food items.
  Future<void> _seedFoodItems(Database db) async {
    const foodItems = [
      FoodItem(name: 'Quarter PERi-PERi Chicken', priceCents: 1099),
      FoodItem(name: 'Half PERi-PERi Chicken', priceCents: 1799),
      FoodItem(name: 'Whole PERi-PERi Chicken', priceCents: 2999),
      FoodItem(name: 'PERi-PERi Chicken Wings', priceCents: 1199),
      FoodItem(name: 'Grilled Chicken Burger', priceCents: 1299),
      FoodItem(name: 'Spicy Chicken Wrap', priceCents: 1199),
      FoodItem(name: 'Chicken Pita', priceCents: 1099),
      FoodItem(name: 'Chicken Rice Bowl', priceCents: 1499),
      FoodItem(name: 'Grilled Chicken Salad', priceCents: 1399),
      FoodItem(name: 'Veggie Burger', priceCents: 1199),
      FoodItem(name: 'PERi-PERi Fries', priceCents: 499),
      FoodItem(name: 'Spicy Rice', priceCents: 449),
      FoodItem(name: 'Garlic Bread', priceCents: 399),
      FoodItem(name: 'Coleslaw', priceCents: 399),
      FoodItem(name: 'Grilled Corn', priceCents: 449),
      FoodItem(name: 'Mashed Potatoes', priceCents: 499),
      FoodItem(name: 'Mixed Green Salad', priceCents: 549),
      FoodItem(name: 'Chocolate Brownie', priceCents: 599),
      FoodItem(name: 'Soft Drink', priceCents: 299),
      FoodItem(name: 'Bottled Water', priceCents: 199),
    ];

    // Uses a batch to efficiently insert the initial menu items.
    final batch = db.batch();

    for (final item in foodItems) {
      batch.insert('food_items', item.toMap());
    }

    await batch.commit(noResult: true);
  }

  // Retrieves all food items in alphabetical order.
  Future<List<FoodItem>> getFoodItems() async {
    final db = await database;

    final results = await db.query('food_items', orderBy: 'name ASC');

    return results.map((map) => FoodItem.fromMap(map)).toList();
  }

  // Checks whether an order plan already exists for a date.
  Future<bool> orderExistsForDate(String date) async {
    final db = await database;

    final results = await db.query(
      'order_plans',
      where: 'date = ?',
      whereArgs: [date],
      limit: 1,
    );

    return results.isNotEmpty;
  }

  // Permanently saves an order plan and its selected food items.
  Future<int> saveOrderPlan(OrderPlan plan) async {
    final db = await database;

    // Validates the order before writing to the database.
    if (plan.targetCostCents <= 0) {
      throw ArgumentError('The daily budget must be positive.');
    }

    if (plan.items.isEmpty) {
      throw ArgumentError('Select at least one food item.');
    }

    // Independently calculates the actual order cost.
    int calculatedTotal = 0;

    for (final entry in plan.items.entries) {
      if (entry.value <= 0 || entry.key.priceCents <= 0) {
        throw ArgumentError('Invalid food item or quantity.');
      }

      calculatedTotal += entry.key.priceCents * entry.value;
    }

    if (calculatedTotal != plan.totalCostCents) {
      throw ArgumentError('The order total is incorrect.');
    }

    if (calculatedTotal > plan.targetCostCents) {
      throw ArgumentError('The order exceeds the daily budget.');
    }

    // Uses a transaction to ensure all records are saved together.
    return await db.transaction((txn) async {
      // Prevents multiple daily plans for the same date.
      final existing = await txn.query(
        'order_plans',
        where: 'date = ?',
        whereArgs: [plan.date],
        limit: 1,
      );

      if (existing.isNotEmpty) {
        throw StateError('An order plan already exists for this date.');
      }

      // Inserts the main order plan and retrieves its generated ID.
      final orderId = await txn.insert('order_plans', plan.toMap());

      // Inserts every selected food item into the order.
      for (final entry in plan.items.entries) {
        final item = entry.key;
        final quantity = entry.value;

        await txn.insert('order_plan_items', {
          'order_plan_id': orderId,
          'food_item_id': item.id,
          'item_name': item.name,
          'price_cents': item.priceCents,
          'quantity': quantity,
        });
      }

      // Returns the ID of the successfully saved order.
      return orderId;
    });
  }

  // Converts a saved database record into an OrderPlan object.
  Future<OrderPlan> _buildOrderPlan(
    DatabaseExecutor db,
    Map<String, dynamic> record,
  ) async {
    final orderId = record['id'] as int;

    // Retrieves all food items associated with the order.
    final itemRecords = await db.query(
      'order_plan_items',
      where: 'order_plan_id = ?',
      whereArgs: [orderId],
      orderBy: 'id ASC',
    );

    final Map<FoodItem, int> items = {};

    // Reconstructs food items using their saved names and prices.
    // This preserves historical prices even if the menu changes.
    for (final itemRecord in itemRecords) {
      final item = FoodItem(
        id: itemRecord['food_item_id'] as int?,
        name: itemRecord['item_name'] as String,
        priceCents: itemRecord['price_cents'] as int,
      );

      items[item] = itemRecord['quantity'] as int;
    }

    // Returns the complete order plan.
    return OrderPlan(
      id: orderId,
      date: record['date'] as String,
      targetCostCents: record['target_cost_cents'] as int,
      totalCostCents: record['total_cost_cents'] as int,
      items: items,
    );
  }

  // Retrieves all saved order plans in descending date order.
  Future<List<OrderPlan>> getAllOrderPlans() async {
    final db = await database;

    return db.transaction((txn) async {
      final records = await txn.query('order_plans', orderBy: 'date DESC');

      final List<OrderPlan> plans = [];

      // Reconstructs each order with its associated food items.
      for (final record in records) {
        plans.add(await _buildOrderPlan(txn, record));
      }

      return plans;
    });
  }

  // Retrieves a specific order plan using its selected date.
  Future<OrderPlan?> getOrderPlanByDate(String date) async {
    final db = await database;

    return db.transaction((txn) async {
      final records = await txn.query(
        'order_plans',
        where: 'date = ?',
        whereArgs: [date],
        limit: 1,
      );

      // Returns null when no order exists for the selected date.
      if (records.isEmpty) {
        return null;
      }

      return _buildOrderPlan(txn, records.first);
    });
  }

  // Validates food item information before database operations.
  void _validateFoodItem(FoodItem item) {
    if (item.name.trim().isEmpty) {
      throw ArgumentError('Food item name cannot be empty.');
    }

    if (item.priceCents <= 0) {
      throw ArgumentError('Food item price must be positive.');
    }
  }

  // CREATE: Inserts a new food item into the database.
  Future<int> addFoodItem(FoodItem item) async {
    _validateFoodItem(item);

    final db = await database;

    return await db.insert('food_items', {
      'name': item.name.trim(),
      'price_cents': item.priceCents,
    });
  }

  // UPDATE: Modifies an existing food item's name and price.
  Future<int> updateFoodItem(FoodItem item) async {
    _validateFoodItem(item);

    if (item.id == null) {
      throw ArgumentError('Food item ID is required.');
    }

    final db = await database;

    return await db.update(
      'food_items',
      {'name': item.name.trim(), 'price_cents': item.priceCents},
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  // DELETE: Removes a food item from the current menu.
  Future<int> deleteFoodItem(int id) async {
    final db = await database;

    return await db.delete('food_items', where: 'id = ?', whereArgs: [id]);
  }

  // UPDATE: Modifies an existing order and its associated food items.
  Future<void> updateOrderPlan(OrderPlan plan) async {
    if (plan.id == null) {
      throw ArgumentError('Order ID is required.');
    }

    if (plan.targetCostCents <= 0) {
      throw ArgumentError('The daily budget must be positive.');
    }

    if (plan.items.isEmpty) {
      throw ArgumentError('Select at least one food item.');
    }

    // Independently calculates the total cost.
    int calculatedTotal = 0;

    for (final entry in plan.items.entries) {
      if (entry.value <= 0 || entry.key.priceCents <= 0) {
        throw ArgumentError('Invalid food item or quantity.');
      }

      calculatedTotal += entry.key.priceCents * entry.value;
    }

    if (calculatedTotal != plan.totalCostCents) {
      throw ArgumentError('The order total is incorrect.');
    }

    if (calculatedTotal > plan.targetCostCents) {
      throw ArgumentError('The order exceeds the daily budget.');
    }

    final db = await database;

    // Ensures the complete update succeeds or is rolled back.
    await db.transaction((txn) async {
      // Prevents two different orders from using the same date.
      final existing = await txn.query(
        'order_plans',
        where: 'date = ? AND id != ?',
        whereArgs: [plan.date, plan.id],
        limit: 1,
      );

      if (existing.isNotEmpty) {
        throw StateError('Another order already exists for this date.');
      }

      // Updates the main order information.
      final affectedRows = await txn.update(
        'order_plans',
        {
          'date': plan.date,
          'target_cost_cents': plan.targetCostCents,
          'total_cost_cents': calculatedTotal,
        },
        where: 'id = ?',
        whereArgs: [plan.id],
      );

      if (affectedRows == 0) {
        throw StateError('Order plan was not found.');
      }

      // Removes the previous item selections.
      await txn.delete(
        'order_plan_items',
        where: 'order_plan_id = ?',
        whereArgs: [plan.id],
      );

      // Inserts the updated food selections.
      for (final entry in plan.items.entries) {
        final item = entry.key;

        await txn.insert('order_plan_items', {
          'order_plan_id': plan.id,
          'food_item_id': item.id,
          'item_name': item.name,
          'price_cents': item.priceCents,
          'quantity': entry.value,
        });
      }
    });
  }

  // DELETE: Permanently removes an existing order plan.
  Future<int> deleteOrderPlan(int id) async {
    final db = await database;

    // Associated order items are automatically deleted
    // through the ON DELETE CASCADE foreign key.
    return await db.delete('order_plans', where: 'id = ?', whereArgs: [id]);
  }
}
