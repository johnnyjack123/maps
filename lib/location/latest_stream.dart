import 'dart:async';

/// A stream that starts with the last value for everyone who listens.
class LatestStream<T extends Object> {
  final _updates = StreamController<T>.broadcast();

  T? get last => _last;
  T? _last;

  late final Stream<T> stream = Stream.multi((listener) {
    if (_last case final last?) listener.add(last);
    final subscription = _updates.stream.listen(
      listener.add,
      onDone: listener.close,
    );
    listener.onCancel = subscription.cancel;
  });

  void add(T value) {
    _last = value;
    _updates.add(value);
  }

  Future<void> close() => _updates.close();
}
