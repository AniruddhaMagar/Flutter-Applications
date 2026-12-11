/// Pure Dart clock abstraction so all date/time logic is deterministic and testable.
abstract interface class Clock {
  DateTime now();
}

/// Production clock backed by the device system clock.
class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}

/// Fixed clock for deterministic unit and widget tests.
class FixedClock implements Clock {
  FixedClock(this._now);

  DateTime _now;

  @override
  DateTime now() => _now;

  void setNow(DateTime value) {
    _now = value;
  }
}
