import 'dart:async';

import '../data/collections.dart';

typedef WatcherCallback = FutureOr<void> Function();
typedef WatcherUnsubscribe = void Function();

/// In-memory local change watcher for collections and preferences,
/// replacing database-level polling.
class LocalWatcher {
  final _collections = _WatchChannel<Collection>();
  final _preferences = _WatchChannel<Preference>();
  bool _disposed = false;

  /// Broadcast stream that emits whenever [collection] changes locally.
  Stream<void> watchCollection(Collection collection) =>
      _collections.watch(collection);

  /// Broadcast stream that emits whenever [preference] changes locally.
  Stream<void> watchPreference(Preference preference) =>
      _preferences.watch(preference);

  /// Registers an awaitable callback invoked on local [collection] changes.
  WatcherUnsubscribe onCollection(
    Collection collection,
    WatcherCallback listener,
  ) {
    if (_disposed) return () {};
    return _collections.listen(collection, listener);
  }

  /// Registers an awaitable callback invoked on local [preference] changes.
  WatcherUnsubscribe onPreference(
    Preference preference,
    WatcherCallback listener,
  ) {
    if (_disposed) return () {};
    return _preferences.listen(preference, listener);
  }

  /// Notifies all local watchers of [collection] and awaits async callbacks.
  Future<void> notifyCollection(Collection collection) async {
    if (_disposed) return;
    await _collections.notify(collection);
  }

  /// Notifies local watchers for each distinct collection in [collections].
  Future<void> notifyCollections(Iterable<Collection> collections) async {
    if (_disposed) return;
    await Future.wait(collections.toSet().map(_collections.notify));
  }

  /// Notifies all local watchers of [preference] and awaits async callbacks.
  Future<void> notifyPreference(Preference preference) async {
    if (_disposed) return;
    await _preferences.notify(preference);
  }

  /// Releases all registered listeners and closes change streams.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _collections.dispose();
    _preferences.dispose();
  }
}

class _WatchChannel<K> {
  final Map<K, List<WatcherCallback>> _listeners = {};
  final StreamController<K> _streamController = StreamController<K>.broadcast();

  Stream<void> watch(K key) =>
      _streamController.stream.where((k) => k == key).map((_) {});

  WatcherUnsubscribe listen(K key, WatcherCallback listener) {
    final list = _listeners.putIfAbsent(key, () => []);
    list.add(listener);
    var active = true;
    return () {
      if (!active) return;
      active = false;
      list.remove(listener);
      if (list.isEmpty) _listeners.remove(key);
    };
  }

  Future<void> notify(K key) async {
    if (!_streamController.isClosed) {
      _streamController.add(key);
    }
    final snapshot = List<WatcherCallback>.of(_listeners[key] ?? const []);
    if (snapshot.isEmpty) return;
    await Future.wait(snapshot.map((fn) => Future.sync(fn)));
  }

  void dispose() {
    _listeners.clear();
    if (!_streamController.isClosed) {
      unawaited(_streamController.close());
    }
  }
}
