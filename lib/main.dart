/// Application entry point, shared task ownership, theme, and named routes.
library;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:random_task/screens/selected_task_screen.dart';

import './screens/create_task_screen.dart';
import './providers/tasks.dart';
import './screens/settings_screen.dart';
import './screens/tasks_overview_screen.dart';

/// Starts the widget tree; storage is owned by the provider inside [MyApp].
void main() {
  runApp(const MyApp());
}

/// Provides one session-scoped [Tasks] instance above all app routes.
class MyApp extends StatelessWidget {
  /// Creates the application root.
  const MyApp({super.key});

  /// Builds the shared provider, MaterialUI theme, and screen route factories.
  ///
  /// `Tasks()` defaults to in-memory storage, with no backend traffic.
  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [ChangeNotifierProvider(create: (_) => Tasks())],
      child: MaterialApp(
        title: 'Random Task Picker',
        theme: ThemeData(
          // The original screens use white labels; current Material defaults
          // need explicit action backgrounds to keep those labels readable.
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF33691E)),
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFF33691E),
            foregroundColor: Colors.white,
          ),
          floatingActionButtonTheme: const FloatingActionButtonThemeData(
            backgroundColor: Color(0xFF33691E),
            foregroundColor: Colors.white,
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF33691E),
              foregroundColor: Colors.white,
            ),
          ),
          fontFamily: 'Lato',
        ),
        home: const TaskOverviewScreen(),
        routes: {
          SettingsScreen.routeName: (context) => const SettingsScreen(),
          CreateTaskScreen.routeName: (context) => const CreateTaskScreen(),
          SelectedTaskScreen.routeName: (context) => const SelectedTaskScreen(),
        },
      ),
    );
  }
}
