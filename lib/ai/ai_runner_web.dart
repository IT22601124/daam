/// Web fallback runner where `dart:isolate` is unavailable.
Future<T> runInBackground<T>(T Function() computation) async {
  // Yield once to let UI frames paint before running synchronous search on web.
  await Future<void>.delayed(Duration.zero);
  return computation();
}
