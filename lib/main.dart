import 'package:material_ui/material_ui.dart';

import 'database/database_helper.dart';

// Main entry point of the Flutter application.
// Initializes the local database before launching the application.

// Initializes and verifies the local SQLite database.

// Initializes the local SQLite database before launching the app.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Creates or opens the persistent SQLite database.
  await DatabaseHelper.instance.database;

  runApp(const MyApp());
}

// Root widget responsible for configuring the application
// and defining the global restaurant-inspired theme.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // Builds the application with its title, theme and home screen.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Nando's Food Planner",

      // Removes the debug banner from the application.
      debugShowCheckedModeBanner: false,

      // Defines the global appearance of the application.
      theme: ThemeData(
        useMaterial3: true,

        // Generates a consistent colour scheme using
        // Nando's-inspired red as the primary colour.
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFC8102E)),

        // Sets a cream background for application screens.
        scaffoldBackgroundColor: const Color(0xFFFFF5E6),

        // Defines the appearance of application toolbars.
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFC8102E),
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
      ),

      // Sets the welcome screen as the initial screen.
      home: const HomeScreen(),
    );
  }
}

// Represents the initial welcome screen of the food planner.
// StatelessWidget is used because this screen does not
// currently require changing data or user interaction.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  // Builds the welcome screen containing the application
  // title, restaurant-inspired emblem and description.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Displays the application title in the top toolbar.
      appBar: AppBar(title: const Text("Nando's Food Planner")),

      // Centres the welcome content on the screen.
      body: const Center(
        child: Padding(
          // Provides spacing around the screen content.
          padding: EdgeInsets.all(24),

          // Arranges the emblem and text vertically.
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Restaurant-inspired flame emblem representing
              // Nando's signature spicy food theme.
              CircleAvatar(
                radius: 50,
                backgroundColor: Color(0xFFC8102E),
                child: Icon(
                  Icons.local_fire_department,
                  size: 65,
                  color: Colors.white,
                ),
              ),

              // Adds vertical spacing below the emblem.
              SizedBox(height: 24),

              // Displays the restaurant name.
              Text(
                "NANDO'S",
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF202020),
                ),
              ),

              SizedBox(height: 12),

              // Describes the main purpose of the application.
              Text(
                'Plan your meals. Stay on budget.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18),
              ),

              SizedBox(height: 24),

              // Introduces the daily food planning feature.
              Text('Your daily food planner', style: TextStyle(fontSize: 16)),
            ],
          ),
        ),
      ),
    );
  }
}
