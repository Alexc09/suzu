import 'dart:async';

/// A value whose every new listener gets the last one at once, then each change.
class LastValueStream<T> {
  LastValueStream(this._value);

  T _value;
  final _changes = StreamController<T>.broadcast(sync: true);

  late final Stream<T> stream = Stream<T>.multi((listener) {
    listener.add(_value);
    final changes = _changes.stream.listen(listener.add, onDone: listener.close);
    listener.onCancel = changes.cancel;
  }, isBroadcast: true);

  void add(T value) {
    if (value == _value) return;
    _value = value;
    _changes.add(value);
  }

  void dispose() => _changes.close();
}
