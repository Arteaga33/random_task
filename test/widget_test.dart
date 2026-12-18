import 'dart:async';

import 'package:duration_picker/duration_picker.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:random_task/main.dart';
import 'package:random_task/providers/task.dart';
import 'package:random_task/providers/tasks.dart';
import 'package:random_task/screens/create_task_screen.dart';
import 'package:random_task/screens/selected_task_screen.dart';
import 'package:random_task/screens/tasks_overview_screen.dart';

// Never use the historical remote backend in widget tests.
class MemoryTasks extends Tasks {
  final List<Task> items = [];
  int fetches = 0;
  bool failFetch = false;
  bool failSave = false;
  Completer<void>? pendingSave;

  @override
  List<Task> get allTask => [...items];
  @override
  Task findById(String id) => items.firstWhere((task) => task.id == id);
  @override
  Future<void> fetchAndSetTasks() async {
    fetches++;
    if (failFetch) throw StateError('Load failed');
    notifyListeners();
  }

  @override
  Future<void> addNewTask(Task task) async {
    await pendingSave?.future;
    if (failSave) throw StateError('Save failed');
    items.add(
      Task(
        id: 'local-${items.length}',
        title: task.title,
        description: task.description,
        duration: task.duration,
        dueDate: task.dueDate,
      ),
    );
    notifyListeners();
  }

  @override
  Future<void> updateTask(String id, Task task) async {
    await pendingSave?.future;
    if (failSave) throw StateError('Save failed');
    items[items.indexWhere((item) => item.id == id)] = task;
    notifyListeners();
  }

  @override
  Future<void> removeTaskById(String id) async {
    items.removeWhere((task) => task.id == id);
    notifyListeners();
  }

  @override
  Task randomTaskChooser() => items.first;
}

Future<void> launch(WidgetTester tester, MemoryTasks tasks) async {
  await tester.pumpWidget(
    ChangeNotifierProvider<Tasks>.value(
      value: tasks,
      child: MaterialApp(
        home: const TaskOverviewScreen(),
        routes: {
          CreateTaskScreen.routeName: (_) => const CreateTaskScreen(),
          SelectedTaskScreen.routeName: (_) => const SelectedTaskScreen(),
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> openCreate(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.add));
  await tester.pumpAndSettle();
}

Future<void> fillForm(
  WidgetTester tester,
  String title,
  String description,
) async {
  await tester.enterText(find.byType(TextFormField).at(0), title);
  await tester.enterText(find.byType(TextFormField).at(1), description);
}

Future<void> save(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.save).first);
  await tester.pumpAndSettle();
}

Task existingTask() => Task(
  id: 'existing',
  title: 'Original title',
  description: 'Original description',
  duration: const Duration(minutes: 40),
  dueDate: DateTime(2020, 1, 2, 13, 45),
);

void main() {
  testWidgets(
    'Duration picker works under migrated Material UI and saves its value',
    (tester) async {
      final tasks = MemoryTasks();
      await launch(tester, tasks);
      await openCreate(tester);
      expect(tester.takeException(), isNull);
      await fillForm(tester, 'Timed task', 'Duration regression');
      tester
          .widget<DurationPicker>(find.byType(DurationPicker))
          .onChange(const Duration(minutes: 75));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await save(tester);
      expect(tasks.items.single.duration, const Duration(minutes: 75));
    },
  );

  testWidgets('Real MyApp starts safely in empty local demo mode', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Random Task Selector'), findsOneWidget);
    expect(
      find.text('No tasks yet. Add a task to get started.'),
      findsOneWidget,
    );
  });

  testWidgets('Legacy white labels have contrasting action backgrounds', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    final theme = tester.widget<MaterialApp>(find.byType(MaterialApp)).theme!;
    final background = theme.appBarTheme.backgroundColor;
    expect(background, isNotNull);
    final contrast = 1.05 / (background!.computeLuminance() + 0.05);
    expect(contrast, greaterThanOrEqualTo(4.5));
    expect(theme.floatingActionButtonTheme.backgroundColor, background);
  });

  testWidgets('Invalid create stays open and whitespace is rejected', (
    tester,
  ) async {
    final tasks = MemoryTasks();
    await launch(tester, tasks);
    await openCreate(tester);
    await fillForm(tester, '   ', '   ');
    await save(tester);
    expect(find.text('Please enter a value'), findsOneWidget);
    expect(find.text('Please enter a valid description.'), findsOneWidget);
    expect(find.byType(CreateTaskScreen), findsOneWidget);
    expect(tasks.items, isEmpty);
  });

  testWidgets('Create persists entered values and returns to overview', (
    tester,
  ) async {
    final tasks = MemoryTasks();
    await launch(tester, tasks);
    await openCreate(tester);
    await fillForm(tester, 'New task', 'New description');
    await save(tester);
    expect(tasks.items.single.title, 'New task');
    expect(tasks.items.single.description, 'New description');
    expect(find.byType(CreateTaskScreen), findsNothing);
    expect(find.text('New task'), findsOneWidget);
  });

  testWidgets(
    'Edit saves changed fields, preserves date and duration, and pops',
    (tester) async {
      final tasks = MemoryTasks()..items.add(existingTask());
      final before = tasks.items.single;
      await launch(tester, tasks);
      await tester.tap(find.byIcon(Icons.edit));
      await tester.pumpAndSettle();
      expect(find.text('No date selected!'), findsNothing);
      await fillForm(tester, 'Edited title', 'Edited description');
      await save(tester);
      expect(tasks.items.single.title, 'Edited title');
      expect(tasks.items.single.description, 'Edited description');
      expect(tasks.items.single.dueDate, before.dueDate);
      expect(tasks.items.single.duration, before.duration);
      expect(find.byType(CreateTaskScreen), findsNothing);
    },
  );

  testWidgets('Save failure stays on form and permits retry', (tester) async {
    final tasks = MemoryTasks()..failSave = true;
    await launch(tester, tasks);
    await openCreate(tester);
    await fillForm(tester, 'Retry task', 'Keep this description');
    await save(tester);
    expect(find.text('Could not save task. Please try again.'), findsOneWidget);
    expect(find.byType(CreateTaskScreen), findsOneWidget);
    expect(find.text('Retry task'), findsOneWidget);
    tasks.failSave = false;
    await save(tester);
    expect(tasks.items.single.title, 'Retry task');
    expect(find.byType(CreateTaskScreen), findsNothing);
  });

  testWidgets('Save waits and disables duplicate submissions', (tester) async {
    final tasks = MemoryTasks()..pendingSave = Completer<void>();
    await launch(tester, tasks);
    await openCreate(tester);
    await fillForm(tester, 'Pending task', 'Pending description');
    await tester.tap(find.byIcon(Icons.save).first);
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.save))
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<FloatingActionButton>(find.byType(FloatingActionButton).last)
          .onPressed,
      isNull,
    );
    expect(find.byType(CreateTaskScreen), findsOneWidget);
    tasks.pendingSave!.complete();
    await tester.pumpAndSettle();
    expect(tasks.items, hasLength(1));
    expect(find.byType(CreateTaskScreen), findsNothing);
  });

  testWidgets('Load failure offers retry without rebuilding fetch loop', (
    tester,
  ) async {
    final tasks = MemoryTasks()..failFetch = true;
    await launch(tester, tasks);
    expect(find.text('Could not load tasks.'), findsOneWidget);
    expect(tasks.fetches, 1);
    tasks.failFetch = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(tasks.fetches, 2);
    expect(find.text('Could not load tasks.'), findsNothing);
  });

  testWidgets('Random opens selected task and delete restores empty state', (
    tester,
  ) async {
    final tasks = MemoryTasks()..items.add(existingTask());
    await launch(tester, tasks);
    await tester.tap(find.byTooltip('Choose a random task'));
    await tester.pumpAndSettle();
    expect(find.byType(SelectedTaskScreen), findsOneWidget);
    expect(find.text('Original description'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete));
    await tester.pumpAndSettle();
    expect(tasks.items, isEmpty);
    expect(
      find.text('No tasks yet. Add a task to get started.'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.casino))
          .onPressed,
      isNull,
    );
  });

  testWidgets(
    'Cancelling date picker does not open time picker or erase existing date',
    (tester) async {
      final tasks = MemoryTasks()..items.add(existingTask());
      final before = tasks.items.single.dueDate;
      await launch(tester, tasks);
      await tester.tap(find.byIcon(Icons.edit));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Due date'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsNothing);
      await save(tester);
      expect(tasks.items.single.dueDate, before);
    },
  );

  testWidgets('Empty launch loads once and disables random selection', (
    tester,
  ) async {
    final tasks = MemoryTasks();
    await launch(tester, tasks);
    expect(tester.takeException(), isNull);
    expect(tasks.fetches, 1);
    expect(
      find.text('No tasks yet. Add a task to get started.'),
      findsOneWidget,
    );
    final random = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.casino),
    );
    expect(random.onPressed, isNull);
    tasks.notifyListeners();
    await tester.pumpAndSettle();
    expect(tasks.fetches, 1);
  });
}
