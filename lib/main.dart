import 'package:material_ui/material_ui.dart';

import 'database/database_helper.dart';
import 'screens/main_screen.dart';

// Initializes the local database before launching the application.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await DatabaseHelper.instance.database;

  runApp(const MyApp());
}

// Configures the application's global restaurant-inspired theme.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Nando's Food Planner",
      debugShowCheckedModeBanner: false,

      // Defines consistent colours throughout the application.
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFC8102E)),
        scaffoldBackgroundColor: const Color(0xFFFFF5E6),

        // Configures the appearance of application toolbars.
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFC8102E),
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
      ),

      // Opens the main navigation screen.
      home: const MainScreen(),
    );
  }
}
