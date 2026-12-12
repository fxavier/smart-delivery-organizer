/// Deterministic clock: each call returns a time one second after the last.
/// Whole seconds match drift's default DateTime precision.
class TestClock {
  TestClock([DateTime? start]) : _next = start ?? DateTime(2026, 3, 2, 8);

  DateTime _next;

  DateTime now() {
    final now = _next;
    _next = _next.add(const Duration(seconds: 1));
    return now;
  }
}
