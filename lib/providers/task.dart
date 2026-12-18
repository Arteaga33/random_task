/// Immutable task values and unused legacy priority labels.
library;

import 'package:flutter/foundation.dart';

/// Legacy priority labels; tasks do not currently store or calculate priority.
enum Priority {
  /// The highest urgency label.
  high,

  /// The intermediate urgency label.
  medium,

  /// The lowest urgency label.
  low,
}

/// Immutable task details exposed to widgets through a [ChangeNotifier].
///
/// Changes are represented by replacing a task in the collection provider;
/// this model does not mutate its fields or notify listeners itself.
class Task with ChangeNotifier {
  /// Identifier assigned by the collection provider or legacy remote backend.
  final String id;

  /// Short, user-facing task name.
  final String title;

  /// Additional details about the work to perform.
  final String description;

  /// Estimated time needed to complete the task.
  final Duration duration;

  /// Deadline selected by the user.
  final DateTime dueDate;

  /// Creates task details; adding to the collection may replace [id].
  Task({
    required this.id,
    required this.title,
    required this.description,

    required this.duration,
    required this.dueDate,
  });
}
