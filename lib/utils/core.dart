import 'package:flutter/widgets.dart';

// ─────────────────────────────────────────────────────────────
// Global reactive stack
// ─────────────────────────────────────────────────────────────

/// Stack of consumers currently tracking dependencies.
final globalConsumers = <Consumer>[];

int _untrackedDepth = 0;

/// The consumer at the top of the tracking stack, or `null` when
/// inside an [untracked] scope.
Consumer? get activeConsumer =>
    _untrackedDepth > 0 ? null : globalConsumers.lastOrNull;

/// Runs [untracked] with dependency tracking disabled.
///
/// Reads inside this scope do **not** register a dependency.
T untracked<T>(T Function() untracked) {
  _untrackedDepth++;
  try {
    return untracked();
  } finally {
    _untrackedDepth--;
  }
}

// ─────────────────────────────────────────────────────────────
// Consumer — a reaction scope
// ─────────────────────────────────────────────────────────────

/// A reaction scope: tracks every [Notifier] it reads during [track],
/// and fires [_onNotify] when any of them change.
///
/// Dependencies are **replaced** on every [track] call, so it is safe
/// to re-track during rebuilds/recomputes without leaking subscriptions.
class Consumer {
  Consumer(this._onNotify);

  final void Function() _onNotify;
  final Set<Notifier> notifiers = {};
  bool _disposed = false;

  /// Runs [track] while recording every [Notifier.link] as a dependency
  /// of this consumer.
  T track<T>(T Function() track) {
    _clearNotifiers();
    globalConsumers.add(this);
    try {
      return track();
    } finally {
      globalConsumers.removeLast();
    }
  }

  void onNotify() {
    if (_disposed) return;
    _onNotify();
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _clearNotifiers();
  }

  void _clearNotifiers() {
    for (final p in notifiers) {
      p.consumers.remove(this);
    }
    notifiers.clear();
  }
}

// ─────────────────────────────────────────────────────────────
// Notifier — the reactive node
// ─────────────────────────────────────────────────────────────

/// A reactive node that can be observed by [Consumer]s.
class Notifier {
  final Set<Consumer> consumers = {};
  bool _disposed = false;

  /// Registers [value]'s dependency edge with the active consumer, if any.
  T link<T>(T value) {
    if (_disposed) return value;
    final consumer = activeConsumer;
    if (consumer != null && !consumer._disposed) {
      consumers.add(consumer);
      consumer.notifiers.add(this);
    }
    return value;
  }

  void notify() {
    if (_disposed) return;
    // Snapshot to allow mutation during iteration.
    for (final consumer in consumers.toList(growable: false)) {
      consumer.onNotify();
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    consumers.clear();
  }
}

// ─────────────────────────────────────────────────────────────
// Signal — mutable reactive value
// ─────────────────────────────────────────────────────────────

/// A writable reactive value.
///
/// ```dart
/// final count = Signal(0);
/// count.value;        // read (tracks)
/// count.value = 1;    // write (notifies)
/// count.peek;         // read (no tracking)
/// ```
class Signal<T> extends Notifier {
  Signal(this._value);

  T _value;

  T get value => link(_value);

  set value(T newValue) {
    if (_value == newValue) return;
    _value = newValue;
    notify();
  }

  /// Reads the value without registering a dependency.
  T get peek => _value;

  /// Sets the value regardless of equality (forces a notification).
  void forceSet(T newValue) {
    _value = newValue;
    notify();
  }

  T call() => value;
}

// ─────────────────────────────────────────────────────────────
// Computed — derived value
// ─────────────────────────────────────────────────────────────

/// A read-only reactive value derived from other [Notifier]s.
///
/// Recomputes lazily when read after a dependency changes.
/// [_compute] must be **pure** — do not mutate signals inside it.
class Computed<T> extends Notifier {
  Computed(this._compute);

  final T Function() _compute;
  late final Consumer _consumer = Consumer(_onNotify);

  T? _value;
  bool _hasValue = false;
  bool _dirty = true;
  bool _computing = false;
  T call() => value;
  T get value {
    if (_dirty && !_computing) {
      _computing = true;
      try {
        _value = _consumer.track(_compute);
        _hasValue = true;
        _dirty = false;
      } finally {
        _computing = false;
      }
    }
    if (!_hasValue) {
      throw StateError('Computed cycle detected or compute threw.');
    }
    return link(_value as T);
  }

  void _onNotify() {
    if (!_dirty) {
      _dirty = true;
      notify();
    }
  }

  @override
  void dispose() {
    _consumer.dispose();
    super.dispose();
  }
}

// ─────────────────────────────────────────────────────────────
// Effect — side effect that re-runs on dependency change
// ─────────────────────────────────────────────────────────────

/// Runs [_effect] immediately, then again whenever any of the
/// [Notifier]s it reads change.
class Effect {
  Effect(this._effect) {
    _consumer.track(_effect);
  }

  final void Function() _effect;
  late final Consumer _consumer = Consumer(_run);

  void _run() => _consumer.track(_effect);

  void dispose() => _consumer.dispose();
}

// ─────────────────────────────────────────────────────────────
// SignalElement — reactive StatelessElement
// ─────────────────────────────────────────────────────────────

/// A [StatelessElement] that rebuilds automatically when any [Notifier]
/// read during [build] changes.
///
/// Use it by overriding `createElement` on your widget, or via
/// [SignalConsumer].
class SignalElement extends StatelessElement {
  SignalElement(super.widget);

  late final _consumer = Consumer(_onNotify);

  void _onNotify() {
    if (mounted && !dirty) {
      markNeedsBuild();
    }
  }

  @override
  Widget build() => _consumer.track(super.build);

  @override
  void unmount() {
    _consumer.dispose();
    super.unmount();
  }
}

final computed = Computed.new;
final signal = Signal.new;
final effect = Effect.new;

/// Base class for reactive widgets.
///
/// Its element rebuilds automatically whenever any [Notifier] read during
/// [build] changes. Extend this for reactive UI — or use the
/// [SignalConsumer.builder] factory for an inline reactive subtree.
abstract class SignalConsumer extends StatelessWidget {
  const SignalConsumer({super.key});

  const factory SignalConsumer.builder({
    required Widget Function(BuildContext context) builder,
    Key? key,
  }) = _SignalBuilder;

  @override
  StatelessElement createElement() => SignalElement(this);
}

class _SignalBuilder extends SignalConsumer {
  const _SignalBuilder({required this.builder, super.key});

  final Widget Function(BuildContext context) builder;

  @override
  Widget build(BuildContext context) => builder(context);
}
