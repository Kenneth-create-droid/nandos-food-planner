import 'package:material_ui/material_ui.dart';

// Displays the restaurant branding and application introduction.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Restaurant-inspired flame emblem.
            CircleAvatar(
              radius: 50,
              backgroundColor: Color(0xFFC8102E),
              child: Icon(
                Icons.local_fire_department,
                size: 65,
                color: Colors.white,
              ),
            ),
            SizedBox(height: 24),
            Text(
              "NANDO'S",
              style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.bold,
                color: Color(0xFF202020),
              ),
            ),
            SizedBox(height: 12),
            Text(
              'Plan your meals. Stay on budget.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18),
            ),
            SizedBox(height: 24),
            Text('Your daily food planner', style: TextStyle(fontSize: 16)),
          ],
        ),
      ),
    );
  }
}
