import 'package:material_ui/material_ui.dart';

// Provides the screen for viewing saved daily order plans.
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.receipt_long, size: 80, color: Color(0xFFC8102E)),
          SizedBox(height: 20),
          Text(
            'My Order Plans',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 12),
          Text('Order planning features coming soon.'),
        ],
      ),
    );
  }
}
