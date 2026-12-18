import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:random_task/providers/task.dart';
import 'package:random_task/providers/tasks.dart';

Task sample(String title) => Task(
  id: '-1',
  title: title,
  description: 'Synthetic test task',
  duration: const Duration(minutes: 20),
  dueDate: DateTime(2027, 1, 1),
);

void main() {
  test('default demo supports CRUD and refresh without HTTP', () async {
    await HttpOverrides.runZoned(
      () async {
        final tasks = Tasks();
        expect(tasks.allTask, isEmpty);
        await tasks.fetchAndSetTasks();
        await tasks.addNewTask(sample('Original'));
        final id = tasks.allTask.single.id;
        expect(id, isNot('-1'));
        await tasks.fetchAndSetTasks();
        expect(tasks.allTask.single.title, 'Original');
        await tasks.updateTask(id, sample('Edited'));
        expect(tasks.findById(id).title, 'Edited');
        expect(tasks.randomTaskChooser().id, id);
        await tasks.removeTaskById(id);
        expect(tasks.allTask, isEmpty);
        tasks.dispose();
      },
      createHttpClient: (_) =>
          throw StateError('Unexpected network request in demo mode'),
    );
  });

  test('empty random selection reports a state error, not RangeError', () {
    final tasks = Tasks();
    expect(tasks.randomTaskChooser, throwsStateError);
    tasks.dispose();
  });

  test('missing delete is harmless and demo ids are unique', () async {
    final tasks = Tasks();
    await tasks.removeTaskById('missing');
    await tasks.addNewTask(sample('One'));
    await tasks.addNewTask(sample('Two'));
    expect(tasks.allTask.map((task) => task.id).toSet(), hasLength(2));
    tasks.dispose();
  });
}
