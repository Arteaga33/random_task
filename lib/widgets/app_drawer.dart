/// Shared drawer that pushes task and settings routes onto the navigator.
library;

import 'package:material_ui/material_ui.dart';

import '../screens/settings_screen.dart';

/// Shared navigation drawer; pushNamed adds routes rather than replacing them.
class AppDrawer extends StatelessWidget {
  /// Creates the task/settings navigation menu.
  const AppDrawer({super.key});

  /// Builds this widget from the current route and provider state.
  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Column(
        children: [
          AppBar(
            title: const Text(
              'Arteaga 33',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.task),
            title: const Text('Tasks'),
            onTap: () {
              Navigator.of(context).pushNamed('/');
            },
          ),
          ListTile(
            leading: const Icon(Icons.settings),
            title: const Text('Filters and settings'),
            onTap: () {
              Navigator.of(context).pushNamed(SettingsScreen.routeName);
            },
          ),
        ],
      ),
    );
  }
}
