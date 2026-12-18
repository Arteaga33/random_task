/// Reactive, scrollable task list and empty state sized for the home screen.
library;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/tasks.dart';
import '../widgets/single_task.dart';

/// Listens to collection changes and builds task rows or a scrollable empty state.
class TasksOverview extends StatelessWidget {
  /// Parent app bar whose preferred height is excluded from the list height.
  final AppBar appBarParentData;

  /// Parent viewport metrics, including the top system inset.
  final MediaQueryData mediaQueryParentData;

  /// Creates a list using layout measurements supplied by the parent screen.
  const TasksOverview({
    required this.appBarParentData,
    required this.mediaQueryParentData,
    super.key,
  });

  /// Builds this widget from the current route and provider state.
  @override
  Widget build(BuildContext context) {
    // Listening lookup rebuilds the rows when Tasks notifies its listeners.
    final taskData = Provider.of<Tasks>(context);

    final tasksList = taskData.allTask;

    // Exclude app bar/top inset and clamp startup zero metrics to zero height.
    double calculateDynamicHeight(AppBar appBar, MediaQueryData mediaQuery) {
      // Android can report zero window metrics during startup. Never pass a
      // negative height to SizedBox while waiting for the real viewport size.
      return (mediaQuery.size.height -
              appBar.preferredSize.height -
              mediaQuery.padding.top)
          .clamp(0.0, double.infinity);
    }

    return SizedBox(
      height: calculateDynamicHeight(appBarParentData, mediaQueryParentData),
      child: tasksList.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              children: const [
                Center(child: Text('No tasks yet. Add a task to get started.')),
              ],
            )
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(15),
              // Reuse existing Task notifier identities, not newly owned instances.
              // Rows receive the immutable value directly; collection changes
              // rebuild this list rather than relying on Task notifications.
              itemBuilder: (context, index) => ChangeNotifierProvider.value(
                value: tasksList[index],
                child: SingleTask(tasksList[index], null),
              ),
              itemCount: tasksList.length,
            ),
    );
  }
}
