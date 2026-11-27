import 'package:material_ui/material_ui.dart';

import '../database/database_helper.dart';
import '../models/order_plan.dart';

// Displays saved meal plans and supports date-based searches.
class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  // Stores the date selected for searching.
  DateTime? _selectedDate;

  // Stores whether a date-based search is currently active.
  bool _isSearching = false;

  // Stores the asynchronous order retrieval operation.
  late Future<List<OrderPlan>> _orders;

  @override
  void initState() {
    super.initState();

    // Retrieves all saved orders when the screen initializes.
    _orders = DatabaseHelper.instance.getAllOrderPlans();
  }

  // Formats a date for SQLite queries and display.
  String _formatDate(DateTime date) {
    return '${date.year}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  // Formats monetary values using two decimal places.
  String _formatMoney(int cents) {
    return '\$${(cents / 100).toStringAsFixed(2)}';
  }

  // Opens the calendar to select a search date.
  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (date != null && mounted) {
      setState(() {
        _selectedDate = date;
      });
    }
  }

  // Retrieves a single order and converts it into a list.
  Future<List<OrderPlan>> _findOrder(String date) async {
    final order = await DatabaseHelper.instance.getOrderPlanByDate(date);

    if (order == null) {
      return [];
    }

    return [order];
  }

  // Searches the database using the selected date.
  void _searchByDate() {
    if (_selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a date first.')),
      );

      return;
    }

    final date = _formatDate(_selectedDate!);

    setState(() {
      _isSearching = true;
      _orders = _findOrder(date);
    });
  }

  // Retrieves all orders in descending date order.
  void _showAllOrders() {
    setState(() {
      _isSearching = false;
      _selectedDate = null;
      _orders = DatabaseHelper.instance.getAllOrderPlans();
    });
  }

  // Refreshes the currently displayed search results.
  Future<void> _refreshOrders() async {
    final future = _isSearching && _selectedDate != null
        ? _findOrder(_formatDate(_selectedDate!))
        : DatabaseHelper.instance.getAllOrderPlans();

    setState(() {
      _orders = future;
    });

    try {
      await future;
    } catch (_) {
      // FutureBuilder displays any database errors.
    }
  }

  // Builds a row containing a label and monetary value.
  Widget _buildSummaryRow(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value,
            style: TextStyle(fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }

  // Builds an expandable card for an individual order plan.
  Widget _buildOrderCard(OrderPlan order) {
    final remaining = order.targetCostCents - order.totalCostCents;

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        key: ValueKey(order.id),

        // Displays the order date.
        leading: const CircleAvatar(
          backgroundColor: Color(0xFFFFE4E8),
          child: Icon(Icons.receipt_long, color: Color(0xFFC8102E)),
        ),

        title: Text(
          order.date,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),

        subtitle: Text(
          'Total: ${_formatMoney(order.totalCostCents)}',
          style: const TextStyle(
            color: Color(0xFFC8102E),
            fontWeight: FontWeight.w600,
          ),
        ),

        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(),

                // Displays the saved financial information.
                _buildSummaryRow(
                  'Target Budget',
                  _formatMoney(order.targetCostCents),
                ),

                _buildSummaryRow(
                  'Total Cost',
                  _formatMoney(order.totalCostCents),
                ),

                _buildSummaryRow(
                  'Remaining Budget',
                  _formatMoney(remaining),
                  color: Colors.green,
                ),

                const Divider(),

                const Text(
                  'Selected Food Items',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 8),

                // Displays every selected food item and quantity.
                ...order.items.entries.map((entry) {
                  final item = entry.key;
                  final quantity = entry.value;

                  final subtotal = item.priceCents * quantity;

                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.restaurant,
                      color: Color(0xFFC8102E),
                    ),
                    title: Text(item.name),
                    subtitle: Text(
                      '$quantity × '
                      '${_formatMoney(item.priceCents)}',
                    ),
                    trailing: Text(
                      _formatMoney(subtotal),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Displays an appropriate message when no orders are found.
  Widget _buildEmptyState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 40),

        const Icon(Icons.search_off, size: 80, color: Color(0xFFC8102E)),

        const SizedBox(height: 16),

        Text(
          _isSearching ? 'No Order Found' : 'No Saved Orders',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 12),

        Text(
          _isSearching
              ? 'No order plan exists for the selected date.'
              : 'Create and save a meal plan using the Planner tab.',
          textAlign: TextAlign.center,
        ),

        if (_isSearching) ...[
          const SizedBox(height: 20),

          OutlinedButton(
            onPressed: _showAllOrders,
            child: const Text('Show All Orders'),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Displays the page heading and search controls.
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'My Order Plans',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 6),

              const Text('View and search your saved daily meal plans.'),

              const SizedBox(height: 16),

              // Opens the date picker.
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _selectDate,
                  icon: const Icon(Icons.calendar_today),
                  label: Text(
                    _selectedDate == null
                        ? 'Select a Date'
                        : _formatDate(_selectedDate!),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              // Provides search and reset controls.
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _searchByDate,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFC8102E),
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.search),
                      label: const Text('Search by Date'),
                    ),
                  ),

                  const SizedBox(width: 10),

                  Expanded(
                    child: OutlinedButton(
                      onPressed: _showAllOrders,
                      child: const Text('Show All'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const Divider(height: 1),

        // Retrieves and displays saved order plans.
        Expanded(
          child: FutureBuilder<List<OrderPlan>>(
            future: _orders,
            builder: (context, snapshot) {
              // Displays a loading indicator during retrieval.
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              // Handles database retrieval errors.
              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Unable to load orders.'),

                      TextButton(
                        onPressed: _refreshOrders,
                        child: const Text('Try Again'),
                      ),
                    ],
                  ),
                );
              }

              final orders = snapshot.data ?? [];

              // Handles empty orders and unsuccessful searches.
              if (orders.isEmpty) {
                return RefreshIndicator(
                  onRefresh: _refreshOrders,
                  child: _buildEmptyState(),
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Displays the number of matching orders.
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      _isSearching
                          ? 'Search Results: ${orders.length}'
                          : 'All Orders (${orders.length})'
                                ' — Newest First',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),

                  // Displays orders in a scrollable list.
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: _refreshOrders,
                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: orders.length,
                        itemBuilder: (context, index) {
                          return _buildOrderCard(orders[index]);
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
