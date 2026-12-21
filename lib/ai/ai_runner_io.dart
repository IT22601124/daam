import 'dart:isolate';

/// Native runner (Android, iOS, macOS, Linux, Windows) using a background isolate
/// so Minimax / Alpha-Beta search never blocks the Flutter UI thread.
Future<T> runInBackground<T>(T Function() computation) {
  return Isolate.run(computation);
}
