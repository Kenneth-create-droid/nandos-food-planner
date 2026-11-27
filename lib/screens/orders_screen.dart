import 'package:material_ui/material_ui.dart';

import '../database/database_helper.dart';
import '../models/order_plan.dart';
import 'edit_order_screen.dart';

// Displays and manages saved daily meal plans.
class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  DateTime? _selectedDate;

  // Stores the date used in the active search.
  String? _activeSearchDate;

  bool _isSearching = false;
  bool _isProcessing = false;

  late Future<List<OrderPlan>> _orders;

  @override
  void initState() {
    super.initState();

    // Retrieves all saved orders.
    _orders = DatabaseHelper.instance.getAllOrderPlans();
  }

  // Formats dates consistently for database queries.
  String _formatDate(DateTime date) {
    return '${date.year}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  // Formats monetary values.
  String _formatMoney(int cents) {
    return '\$${(cents / 100).toStringAsFixed(2)}';
  }

  // Displays feedback messages.
  void _showMessage(String message, {bool success = false}) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? Colors.green : Colors.red,
      ),
    );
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

  // Retrieves a specific order using its date.
  Future<List<OrderPlan>> _findOrder(String date) async {
    final order = await DatabaseHelper.instance.getOrderPlanByDate(date);

    return order == null ? [] : [order];
  }

  // Searches for an order on the selected date.
  void _searchByDate() {
    if (_selectedDate == null) {
      _showMessage('Please select a date first.');
      return;
    }

    final date = _formatDate(_selectedDate!);

    setState(() {
      _isSearching = true;
      _activeSearchDate = date;
      _orders = _findOrder(date);
    });
  }

  // Retrieves all orders in descending date order.
  void _showAllOrders() {
    setState(() {
      _isSearching = false;
      _selectedDate = null;
      _activeSearchDate = null;
      _orders = DatabaseHelper.instance.getAllOrderPlans();
    });
  }

  // Refreshes the currently displayed results.
  Future<void> _refreshOrders() async {
    final future = _isSearching && _activeSearchDate != null
        ? _findOrder(_activeSearchDate!)
        : DatabaseHelper.instance.getAllOrderPlans();

    setState(() {
      _orders = future;
    });

    try {
      await future;
    } catch (_) {
      // FutureBuilder handles retrieval errors.
    }
  }

  // UPDATE: Opens the order editing screen.
  Future<void> _editOrder(OrderPlan order) async {
    if (_isProcessing) return;

    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (context) => EditOrderScreen(order: order)),
    );

    if (!mounted) return;

    if (updated == true) {
      // Shows all orders because the date may have changed.
      _showAllOrders();

      _showMessage('Order plan updated successfully.', success: true);
    }
  }

  // DELETE: Requests confirmation and removes an order.
  Future<void> _deleteOrder(OrderPlan order) async {
    if (_isProcessing || order.id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Order Plan'),
          content: Text(
            'Are you sure you want to delete the order '
            'for ${order.date}?\n\n'
            'This action cannot be undone.',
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
      // Deletes the order and associated food selections.
      final affectedRows = await DatabaseHelper.instance.deleteOrderPlan(
        order.id!,
      );

      if (!mounted) return;

      if (affectedRows == 0) {
        _showMessage('Order plan was not found.');
        return;
      }

      await _refreshOrders();

      if (!mounted) return;

      _showMessage('Order plan deleted successfully.', success: true);
    } catch (error) {
      if (!mounted) return;

      _showMessage('Unable to delete order: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  // Builds a financial summary row.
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

  // Builds an expandable order card.
  Widget _buildOrderCard(OrderPlan order) {
    final remaining = order.targetCostCents - order.totalCostCents;

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        key: ValueKey(order.id),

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

                // Displays saved food items and quantities.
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

                const Divider(),

                const SizedBox(height: 8),

                // Provides order update and delete operations.
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _isProcessing
                            ? null
                            : () => _editOrder(order),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFC8102E),
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.edit),
                        label: const Text('Edit Order'),
                      ),
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isProcessing
                            ? null
                            : () => _deleteOrder(order),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFC8102E),
                        ),
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Delete'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Displays a message when no orders are found.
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
              ? 'No order plan exists for $_activeSearchDate.'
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

              const Text('View and manage your saved daily meal plans.'),

              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _isProcessing ? null : _selectDate,
                  icon: const Icon(Icons.calendar_today),
                  label: Text(
                    _selectedDate == null
                        ? 'Select a Date'
                        : _formatDate(_selectedDate!),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              // Provides date search and reset controls.
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isProcessing ? null : _searchByDate,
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
                      onPressed: _isProcessing ? null : _showAllOrders,
                      child: const Text('Show All'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const Divider(height: 1),

        if (_isProcessing) const LinearProgressIndicator(),

        // READ: Retrieves and displays saved order plans.
        Expanded(
          child: FutureBuilder<List<OrderPlan>>(
            future: _orders,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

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

              if (orders.isEmpty) {
                return RefreshIndicator(
                  onRefresh: _refreshOrders,
                  child: _buildEmptyState(),
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
