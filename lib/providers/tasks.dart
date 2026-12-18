/// Session-only task collection with an opt-in, unfinished legacy REST path.
library;

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:random_task/models/http_exception.dart';
import 'dart:math';

import './task.dart';

/// Owns the task collection and notifies listeners when its contents change.
///
/// The app uses session-only storage by default. Legacy remote operations remain
/// available only when a caller explicitly constructs this with `localOnly: false`.
/// That path uses unauthenticated Firebase REST and has incomplete response
/// validation and rollback; it is not production-ready and should not be enabled.
class Tasks with ChangeNotifier {
  /// Safe default for this legacy demo: tasks live only for this app session.
  /// The old remote implementation is retained, but is not enabled by the UI.
  Tasks({this.localOnly = true});

  /// Whether operations stay in memory and never contact the remote backend.
  ///
  /// Local tasks are not persisted across app restarts.
  final bool localOnly;
  // Monotonic counter owned by this provider; resets with the app session.
  int _nextLocalId = 0;

  /// Copies immutable details while assigning the collection-owned identifier.
  Task _withId(Task task, String id) => Task(
    id: id,
    title: task.title,
    description: task.description,
    duration: task.duration,
    dueDate: task.dueDate,
  );
  // Canonical collection: only mutations here affect provider state.
  List<Task> _taskItems = [];

  /// A shallow copy of tasks in collection order.
  ///
  /// Adding or removing entries in this list does not change the provider.
  /// Task instances are shared, but their detail fields are immutable.
  List<Task> get allTask {
    return [..._taskItems];
  }

  /// Finds a task by [id], throwing [StateError] if it is absent.
  Task findById(String id) {
    return _taskItems.firstWhere((task) => task.id == id);
  }

  /// Reads hours/minutes from the legacy duration string; seconds are ignored.
  /// Malformed numeric components throw rather than being silently repaired.
  Duration _parseDuration(String s) {
    int hours = 0;
    int minutes = 0;
    List<String> parts = s.split(':');
    if (parts.length > 2) {
      hours = int.parse(parts[parts.length - 3]);
    }
    if (parts.length > 1) {
      minutes = int.parse(parts[parts.length - 2]);
    }
    return Duration(hours: hours, minutes: minutes);
  }

  /// Refreshes from the legacy backend only when [localOnly] is false.
  ///
  /// In local mode this is a no-op, preserving tasks without notifying listeners.
  /// Remote transport or decoding failures propagate to the caller.
  /// The legacy GET path does not validate HTTP status before decoding.
  Future<void> fetchAndSetTasks() async {
    // A refresh must not erase locally created demo tasks or contact Firebase.
    if (localOnly) return;

    final url = Uri.parse(
      'https://random-task-selector-default-rtdb.firebaseio.com/tasks.json',
    );
    try {
      final response = await http.get(url);
      final extractedData = json.decode(response.body) as Map<String, dynamic>?;
      if (extractedData == null) {
        _taskItems = [];
        notifyListeners();
        return;
      }
      final List<Task> loadedTask = [];
      extractedData.forEach((taskId, taskData) {
        loadedTask.add(
          Task(
            id: taskId,
            title: taskData['title'],
            description: taskData['description'],
            duration: _parseDuration(taskData['duration']),
            dueDate: DateTime.parse(taskData['duedate']),
          ),
        );
      });
      _taskItems = loadedTask;
      notifyListeners();
    } catch (error) {
      rethrow;
    }
  }

  /// Removes the task identified by [id]; an unknown identifier is a no-op.
  ///
  /// Legacy remote mode removes optimistically and restores the task on an HTTP
  /// error response before throwing [HttpException]. Transport errors propagate
  /// without restoring the optimistically removed item.
  Future<void> removeTaskById(String id) async {
    final index = _taskItems.indexWhere((task) => task.id == id);
    if (index < 0) return;
    if (localOnly) {
      _taskItems.removeAt(index);
      notifyListeners();
      return;
    }

    final url = Uri.parse(
      'https://random-task-selector-default-rtdb.firebaseio.com/tasks/$id.json',
    );
    final existingTaskIndex = _taskItems.indexWhere((task) => task.id == id);
    Task? existingTask = _taskItems[existingTaskIndex];

    _taskItems.removeAt(existingTaskIndex);
    notifyListeners();

    final response = await http.delete(url);

    if (response.statusCode >= 400) {
      _taskItems.insert(existingTaskIndex, existingTask);
      notifyListeners();
      throw HttpException('Could not delete!');
    }
    // Legacy cleanup touches a shallow copy, not the canonical collection.
    allTask.removeWhere((task) => task.id == id);
    notifyListeners();

    existingTask = null;
  }

  /// Adds [newTask] with a generated identifier and notifies listeners.
  ///
  /// Local identifiers are unique within this provider's lifetime. Legacy remote
  /// mode uses the backend's identifier and propagates request or decoding errors.
  /// Its POST response is decoded without explicit HTTP status validation.
  Future<void> addNewTask(Task newTask) async {
    if (localOnly) {
      _taskItems.add(_withId(newTask, 'demo-${++_nextLocalId}'));
      notifyListeners();
      return;
    }

    final url = Uri.parse(
      'https://random-task-selector-default-rtdb.firebaseio.com/tasks.json',
    );
    try {
      final response = await http.post(
        url,
        body: json.encode({
          'title': newTask.title,
          'description': newTask.description,
          'duedate': newTask.dueDate.toString(),
          'duration': newTask.duration.toString(),
        }),
      );

      final addTaskApp = Task(
        id: json.decode(response.body)['name'],
        title: newTask.title,
        description: newTask.description,
        duration: newTask.duration,
        dueDate: newTask.dueDate,
      );

      _taskItems.add(addTaskApp);

      notifyListeners();
    } catch (error) {
      rethrow;
    }
    // Legacy insertion affects only the returned copy; _taskItems was updated above.
    allTask.insert(0, newTask);
  }

  /// Replaces the task at [id] and notifies listeners after updating it.
  ///
  /// Local mode preserves [id] and throws [StateError] if it no longer exists.
  /// Legacy remote mode ignores missing IDs and propagates transport failures,
  /// but does not check PATCH status before replacing the local value.
  Future<void> updateTask(String id, Task updatedTask) async {
    if (localOnly) {
      final index = _taskItems.indexWhere((task) => task.id == id);
      if (index < 0) throw StateError('Task no longer exists.');
      _taskItems[index] = _withId(updatedTask, id);
      notifyListeners();
      return;
    }

    final taskIndex = _taskItems.indexWhere((prod) => prod.id == id);
    if (taskIndex >= 0) {
      final url = Uri.parse(
        'https://random-task-selector-default-rtdb.firebaseio.com/tasks/$id.json',
      );
      await http.patch(
        url,
        body: json.encode({
          'title': updatedTask.title,
          'description': updatedTask.description,
          'duedate': updatedTask.dueDate.toString(),
          'duration': updatedTask.duration.toString(),
        }),
      );
      _taskItems[taskIndex] = updatedTask;
      notifyListeners();
    }
  }

  /// Returns a uniformly random task without changing the collection.
  ///
  /// Throws [StateError] when there are no tasks to choose from.
  Task randomTaskChooser() {
    if (_taskItems.isEmpty) throw StateError('Add a task before choosing one.');

    Random randomObject = Random();
    Task radomTask = _taskItems[randomObject.nextInt(_taskItems.length)];
    return radomTask;
  }
}
