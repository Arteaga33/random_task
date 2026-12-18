/// Transient settings controls; these values do not configure app behavior.
library;

import 'package:material_ui/material_ui.dart';

import '../widgets/app_drawer.dart';

/// Shows prototype switches that affect only this route's temporary UI state.
class SettingsScreen extends StatefulWidget {
  /// Settings route; no arguments are consumed.
  static const routeName = '/settings';

  /// Creates a page whose switches reset when its state is recreated.
  const SettingsScreen({super.key});

  /// Creates the transient switch state.
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

/// Owns local switch values, not saved preferences or task filters.
class _SettingsScreenState extends State<SettingsScreen> {
  // Visual switch only: not connected to speech, timers, or notifications.
  var _toggleVoice = true;
  // Visual urgency switches do not filter the collection or compute priority.
  var _highUrgency = true;
  // Independent local value for the medium-urgency prototype control.
  var _mediumUrgency = true;
  // Low-urgency value; its existing visible title incorrectly says Medium.
  var _lowUrgencency = true;

  /// Builds a controlled switch; each caller updates its own value via setState.
  Widget _buildSwitchListTile(
    String title,
    String description,
    bool currentValue,
    Function(bool newValue) updateValue,
  ) {
    return SwitchListTile(
      title: Text(title),
      subtitle: Text(description),
      value: currentValue,
      onChanged: updateValue,
    );
  }

  /// Builds this widget from the current route and provider state.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Filters and settings',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        ),
      ),
      drawer: const AppDrawer(),
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            child: const Text(
              'Adjust your preferences, voice and tasks urgency.',
            ),
          ),
          Expanded(
            child: ListView(
              children: [
                const Divider(),
                _buildSwitchListTile(
                  'Voice Notification.',
                  'Toggle the voice sound of selected task and configured timers.',
                  _toggleVoice,
                  (newValue) {
                    setState(() {
                      _toggleVoice = newValue;
                    });
                  },
                ),
                const Divider(),
                _buildSwitchListTile(
                  'High Urgency.',
                  'Show high urgency tasks',
                  _highUrgency,
                  (newValue) {
                    setState(() {
                      _highUrgency = newValue;
                    });
                  },
                ),
                const Divider(),
                _buildSwitchListTile(
                  'Medium Urgency.',
                  'Show medium urgency tasks',
                  _mediumUrgency,
                  (newValue) {
                    setState(() {
                      _mediumUrgency = newValue;
                    });
                  },
                ),
                const Divider(),
                _buildSwitchListTile(
                  'Medium Urgency.',
                  'Show low urgency tasks',
                  _lowUrgencency,
                  (newValue) {
                    setState(() {
                      _lowUrgencency = newValue;
                    });
                  },
                ),
                const Divider(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
