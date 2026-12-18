/// Create/edit form with copy-on-write task values and cancellable pickers.
library;

import 'package:duration_picker/duration_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/task.dart';
import '../providers/tasks.dart';

/// Edits an existing task by route ID, or creates a new task without arguments.
class CreateTaskScreen extends StatefulWidget {
  /// Named route accepting an optional existing task ID as a String.
  static const routeName = '/create-task';

  /// Creates the form shell; route arguments are read by its state.
  const CreateTaskScreen({super.key});

  /// Creates the form-owned draft and focus state.
  @override
  State<CreateTaskScreen> createState() => _CreateTaskScreenState();
}

/// Owns form focus, the editable draft, picker selection, and save progress.
class _CreateTaskScreenState extends State<CreateTaskScreen> {
  // Focus nodes belong to this state and are released in dispose.
  final _descriptionFocusNode = FocusNode();
  final _pickDateFocusNode = FocusNode();
  // One key coordinates field validation and onSaved callbacks.
  final _form = GlobalKey<FormState>();

  // Null until chosen for a new task; the draft still has a default due date.
  DateTime? _selectedDate;

  // Copy-on-write draft: callbacks replace Task instead of mutating its fields.
  Task _editedTask = Task(
    // Sentinel ID distinguishes a new draft from a provider-owned task.
    id: '-1',
    title: '',
    description: '',
    duration: Duration.zero,
    dueDate: DateTime.now(),
  );

  // Text-field seeds loaded once; subsequent edits live in the form fields.
  var _initValues = {
    'title': '',
    'description': '',
    'duedate': '',
    'duration': '',
  };

  // Prevent dependency changes from overwriting the current draft.
  var _isInit = false;
  // Blocks duplicate saves and pointer edits while the provider operation runs.
  var _isLoading = false;

  /// Loads an optional route ID once, after route context becomes available.
  /// A missing ID is a new task; an unknown existing ID fails provider lookup.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInit && ModalRoute.of(context)?.settings.arguments != null) {
      final taskId = ModalRoute.of(context)?.settings.arguments as String;
      _editedTask = context.read<Tasks>().findById(taskId);
      _selectedDate = _editedTask.dueDate;
      _initValues = {
        'title': _editedTask.title,
        'description': _editedTask.description,
        'duedate': _editedTask.dueDate.toString(),
        'duration': _editedTask.duration.toString(),
      };
    }
    _isInit = true;
  }

  /// Releases the focus resources created by this state.
  @override
  void dispose() {
    _descriptionFocusNode.dispose();
    _pickDateFocusNode.dispose();
    super.dispose();
  }

  /// Validates first, saves every field into the draft, then creates or updates.
  /// Uses a non-listening provider read for this command. After each async result,
  /// mounted checks prevent navigation, messages, or setState on disposed state.
  /// Failures leave the form open and display a retry message.
  Future<void> _saveForm() async {
    if (_isLoading || _form.currentState?.validate() != true) return;
    // Apply all current field values before either create or update.
    _form.currentState!.save();
    setState(() => _isLoading = true);
    final tasks = context.read<Tasks>();
    try {
      if (_editedTask.id == '-1') {
        await tasks.addNewTask(_editedTask);
      } else {
        await tasks.updateTask(_editedTask.id, _editedTask);
      }
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save task. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Collects date and time before committing either to the draft.
  /// Cancelling either dialog preserves the old deadline; mounted checks protect
  /// the second dialog and state update if this route closes while awaiting.
  Future<void> _presentDatePicker() async {
    _descriptionFocusNode.unfocus();
    final now = DateTime.now();
    final initialDate = _selectedDate ?? _editedTask.dueDate;
    // Older tasks can have past due dates; keep them editable without assertions.
    final firstDate = initialDate.isBefore(now) ? initialDate : now;
    final lastDate = DateTime(now.year + 10, 12, 31);
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: initialDate.isAfter(lastDate) ? initialDate : lastDate,
    );
    if (!mounted || selectedDate == null) return;
    final selectedHour = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initialDate),
    );
    if (!mounted || selectedHour == null) return;
    setState(() {
      _selectedDate = DateTime(
        selectedDate.year,
        selectedDate.month,
        selectedDate.day,
        selectedHour.hour,
        selectedHour.minute,
      );
      _editedTask = Task(
        id: _editedTask.id,
        title: _editedTask.title,
        description: _editedTask.description,
        duration: _editedTask.duration,
        dueDate: _selectedDate!,
      );
    });
  }

  /// Builds this widget from the current route and provider state.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Task', style: TextStyle(color: Colors.white)),
        actions: [
          IconButton(
            tooltip: 'Save task',
            onPressed: _isLoading ? null : _saveForm,
            icon: const Icon(Icons.save, color: Colors.white),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: AbsorbPointer(
            absorbing: _isLoading,
            child: Form(
              key: _form,
              child: ListView(
                children: [
                  TextFormField(
                    initialValue: _initValues['title'],
                    decoration: const InputDecoration(labelText: 'Title'),
                    textInputAction: TextInputAction.next,
                    onFieldSubmitted: (_) {
                      FocusScope.of(
                        context,
                      ).requestFocus(_descriptionFocusNode);
                    },
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter a value';
                      }
                      return null;
                    },
                    onSaved: (value) {
                      // Preserve the other immutable draft fields when saving title.
                      _editedTask = Task(
                        id: _editedTask.id,
                        title: value.toString(),
                        description: _editedTask.description,
                        duration: _editedTask.duration,
                        dueDate: _editedTask.dueDate,
                      );
                    },
                  ),
                  TextFormField(
                    initialValue: _initValues['description'],
                    decoration: const InputDecoration(labelText: 'Description'),
                    onFieldSubmitted: (_) {
                      FocusScope.of(context).requestFocus(_pickDateFocusNode);
                    },
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter a valid description.';
                      }
                      return null;
                    },
                    onSaved: (value) {
                      // Merge description into the draft already updated by title.
                      _editedTask = Task(
                        id: _editedTask.id,
                        title: _editedTask.title,
                        description: value.toString(),
                        duration: _editedTask.duration,
                        dueDate: _editedTask.dueDate,
                      );
                    },
                    focusNode: _descriptionFocusNode,
                    onEditingComplete: () {
                      setState(() {});
                    },
                  ),
                  ElevatedButton(
                    focusNode: _pickDateFocusNode,
                    onPressed: _isLoading ? null : _presentDatePicker,
                    child: const Text(
                      'Due date',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                  _selectedDate == null
                      ? const Center(child: Text('No date selected!'))
                      : Center(
                          child: Text(
                            '${DateFormat.yMMMMEEEEd().format(_selectedDate!)}'
                            '  at: ${DateFormat.Hm().format(_selectedDate!)}',
                          ),
                        ),
                  const Divider(),
                  const Text('Duration:'),
                  DurationPicker(
                    duration: _editedTask.duration,
                    baseUnit: BaseUnit.minute,
                    // Picker changes replace only the duration in the draft.
                    onChange: (selectedDuration) {
                      setState(() {
                        _editedTask = Task(
                          id: _editedTask.id,
                          title: _editedTask.title,
                          description: _editedTask.description,
                          duration: selectedDuration,
                          dueDate: _editedTask.dueDate,
                        );
                      });
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      floatingActionButton: Container(
        margin: const EdgeInsets.all(15),
        child: FloatingActionButton(
          tooltip: 'Save task',
          onPressed: _isLoading ? null : _saveForm,
          child: _isLoading
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save, color: Colors.white),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }
}
