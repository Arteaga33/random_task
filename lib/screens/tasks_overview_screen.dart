/// Home screen coordinating refresh, navigation, and random selection.
library;

import 'package:material_ui/material_ui.dart';
import 'package:random_task/screens/create_task_screen.dart';
import 'package:provider/provider.dart';
import 'package:random_task/screens/selected_task_screen.dart';

import '../widgets/tasks_overview.dart';
import '../widgets/app_drawer.dart';
import '../providers/tasks.dart';

/// Home page for listing, refreshing, creating, and choosing tasks.
class TaskOverviewScreen extends StatefulWidget {
  /// Creates the home page; no route arguments are required.
  const TaskOverviewScreen({super.key});

  /// Creates refresh and navigation coordination state.
  @override
  State<TaskOverviewScreen> createState() => _TaskOverviewScreenState();
}

/// Owns refresh status; task data remains owned by the shared provider.
class _TaskOverviewScreenState extends State<TaskOverviewScreen> {
  // Drives the spinner and disables selection until refresh completes.
  bool _isLoading = true;
  // Enables retry UI without replacing the provider's existing collection.
  bool _loadFailed = false;

  /// Schedules the initial refresh after the first frame, not during build.
  @override
  void initState() {
    super.initState();
    // Providers may notify synchronously; wait until the first build finishes.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refreshTasks();
    });
  }

  /// Runs a non-listening provider command; local mode leaves tasks unchanged.
  /// Mounted checks guard state updates if navigation disposes this page mid-fetch.
  Future<void> _refreshTasks() async {
    setState(() {
      _isLoading = true;
      _loadFailed = false;
    });
    try {
      await context.read<Tasks>().fetchAndSetTasks();
    } catch (_) {
      if (mounted) _loadFailed = true;
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Guards the empty collection before choosing and pushes its ID to details.
  /// The provider also guards emptiness for callers outside this screen.
  void _chooseRandomTask() {
    final tasks = context.read<Tasks>();
    if (tasks.allTask.isEmpty) return;
    Navigator.of(context).pushNamed(
      SelectedTaskScreen.routeName,
      arguments: tasks.randomTaskChooser().id,
    );
  }

  /// Builds this widget from the current route and provider state.
  @override
  Widget build(BuildContext context) {
    // Watch rebuilds selection availability after collection notifications.
    final hasTasks = context.watch<Tasks>().allTask.isNotEmpty;
    final mediaQuery = MediaQuery.of(context);
    final myAppBar = AppBar(
      title: const Text(
        'Random Task Selector',
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
      ),
      actions: [
        const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text('Good', style: TextStyle(color: Colors.white)),
            Text(' Luck', style: TextStyle(color: Colors.white)),
          ],
        ),
        IconButton(
          tooltip: 'Choose a random task',
          onPressed: !_isLoading && !_loadFailed && hasTasks
              ? _chooseRandomTask
              : null,
          icon: const Icon(Icons.casino),
        ),
      ],
    );
    return Scaffold(
      appBar: myAppBar,
      drawer: const AppDrawer(),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _loadFailed
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Could not load tasks.'),
                  TextButton(
                    onPressed: _refreshTasks,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _refreshTasks,
              child: TasksOverview(
                appBarParentData: myAppBar,
                mediaQueryParentData: mediaQuery,
              ),
            ),
      floatingActionButton: Container(
        margin: const EdgeInsets.all(15),
        child: FloatingActionButton(
          child: const Icon(Icons.add, color: Colors.white),
          onPressed: () {
            Navigator.of(context).pushNamed(CreateTaskScreen.routeName);
          },
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }
}
