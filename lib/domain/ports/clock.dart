/// Fonte de tempo de parede. Injetada para que offline e autosave sejam
/// testáveis sem esperar de verdade (decisão D9).
abstract interface class Clock {
  DateTime nowUtc();
}

class SystemClock implements Clock {
  const SystemClock();
  @override
  DateTime nowUtc() => DateTime.now().toUtc();
}

/// Relógio controlado manualmente, para testes.
class FakeClock implements Clock {
  FakeClock(this._now);
  DateTime _now;

  @override
  DateTime nowUtc() => _now;

  void set(DateTime value) => _now = value.toUtc();
  void advance(Duration d) => _now = _now.add(d);
}
