/// Exception type used by the retained legacy remote deletion path.
library;

/// User-facing failure reported by the legacy remote task backend.
class HttpException implements Exception {
  /// Explanation of the failed operation.
  final String message;

  /// Creates an exception with the supplied user-facing [message].
  HttpException(this.message);

  /// Returns [message] without an exception-type prefix.
  @override
  String toString() {
    return message;
  }
}
