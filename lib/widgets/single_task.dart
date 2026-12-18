/// Task row with edit navigation and collection deletion actions.
library;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:random_task/screens/create_task_screen.dart';

import '../providers/task.dart';
import '../providers/tasks.dart';

/// Renders a supplied immutable task and forwards actions to the collection.
class SingleTask extends StatelessWidget {
  /// Task snapshot supplied by the listening parent list.
  final Task singleTask;

  /// Creates one row with the supplied task and optional positional widget key.
  const SingleTask(this.singleTask, Key? key) : super(key: key);

  /// Builds this widget from the current route and provider state.
  @override
  Widget build(BuildContext context) {
    // Commands do not subscribe here; the parent list listens for replacements.
    final allTask = Provider.of<Tasks>(context, listen: false);

    return Card(
      elevation: 7,
      margin: const EdgeInsets.symmetric(vertical: 9, horizontal: 5),
      child: SizedBox(
        height: 80,
        child: ListTile(
          leading: const SizedBox(
            height: 80,
            width: 20,
            child: Icon(Icons.task_outlined),
          ),
          title: Text(singleTask.title),
          subtitle: SizedBox(
            height: 50,
            child: SingleChildScrollView(child: Text(singleTask.description)),
          ),
          trailing: SizedBox(
            width: 100, //Can be inprove dynamically
            child: Row(
              children: [
                IconButton(
                  onPressed: () {
                    Navigator.of(context).pushNamed(
                      CreateTaskScreen.routeName,
                      arguments: singleTask.id,
                    );
                  },
                  icon: const Icon(Icons.edit),
                ),
                IconButton(
                  onPressed: () {
                    // Local deletion is immediate; this callback does not await
                    // or surface failures from the disabled legacy remote path.
                    allTask.removeTaskById(singleTask.id);
                  },
                  icon: Icon(
                    Icons.delete,
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
