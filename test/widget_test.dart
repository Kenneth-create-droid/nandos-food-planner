import 'package:flutter_test/flutter_test.dart';
import 'package:nandos_food_planner/main.dart';

void main() {
  // Verifies that the restaurant welcome screen renders correctly.
  testWidgets('Restaurant welcome screen displays correctly', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    // Verify the application title and restaurant branding.
    expect(find.text("Nando's Food Planner"), findsOneWidget);
    expect(find.text("NANDO'S"), findsOneWidget);

    // Verify that the application description is displayed.
    expect(find.text('Plan your meals. Stay on budget.'), findsOneWidget);
  });
}
