import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:random_task/providers/tasks.dart';
import 'package:random_task/widgets/tasks_overview.dart';

void main() {
  testWidgets('Task list tolerates startup before window metrics arrive', (
    tester,
  ) async {
    // Android can initially report a zero-sized viewport. The parent still
    // supplies layout constraints while its MediaQuery metrics catch up.
    for (final height in [0.0, 40.0, 800.0]) {
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => Tasks(),
          child: MaterialApp(
            home: Scaffold(
              body: TasksOverview(
                appBarParentData: AppBar(),
                mediaQueryParentData: MediaQueryData(
                  size: Size(400, height),
                  padding: const EdgeInsets.only(top: 24),
                ),
              ),
            ),
          ),
        ),
      );
      expect(
        tester.takeException(),
        isNull,
        reason: 'Window height $height must not produce negative constraints',
      );
    }
    expect(
      find.text('No tasks yet. Add a task to get started.'),
      findsOneWidget,
    );
  });
}
