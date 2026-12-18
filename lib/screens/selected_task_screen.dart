/// Selected-task details and an on-demand text-to-speech action.
library;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../providers/tasks.dart';

/// Displays the task identified by a required existing String route argument.
class SelectedTaskScreen extends StatelessWidget {
  /// Named details route; callers pass the selected task ID as arguments.
  static const routeName = '/selected-task';

  /// Creates the details page without owning a task or speech lifecycle.
  const SelectedTaskScreen({super.key});

  /// Builds this widget from the current route and provider state.
  @override
  Widget build(BuildContext context) {
    // Non-listening lookup: this page does not subscribe to collection changes.
    // Missing/unknown arguments fail findById rather than showing a fallback.
    final randomTaskId = ModalRoute.of(context)?.settings.arguments;
    final choosenTask = Provider.of<Tasks>(
      context,
      listen: false,
    ).findById(randomTaskId.toString());
    // Legacy ownership: a new engine wrapper is created on every build.
    // This stateless screen does not stop or dispose speech on navigation.
    final FlutterTts flutterTtsDescription = FlutterTts();

    // Configure speech only on button press; engine failures currently propagate.
    speakDescription() async {
      await flutterTtsDescription.setLanguage("en-US");
      await flutterTtsDescription.setPitch(0.7);
      await flutterTtsDescription.setSpeechRate(0.7);
      await flutterTtsDescription.speak(choosenTask.description);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          choosenTask.title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Center(
        child: Column(
          children: [
            Text(
              choosenTask.description,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            ElevatedButton(
              onPressed: speakDescription,
              child: const Text('Say the damn thing'),
            ),
          ],
        ),
      ),
    );
  }
}
