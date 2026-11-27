import 'package:flutter/widgets.dart';

import 'package:ideal_store/utils/core.dart';
import 'package:ideal_store/utils/shop_route.dart';

/// A single destination in the [StoreDelegate] stack.
///
/// Subclasses carry their parameters as fields and render themselves in
/// [build]; the delegate wraps each route in a [ShopPage] inside the root
/// [Navigator], so the route *is* the widget.
///
/// Extends [SignalConsumer], so [build] may read [Signal]s/`Computed`s
/// directly — the route rebuilds itself when they change.
abstract class StoreRoute extends SignalConsumer {
  const StoreRoute({super.key});

  /// Stable identity used for diagnostics and [StoreRouteParser].
  /// Override in parameterized routes, e.g. `'product:$productId'`.
  String get pageKey => runtimeType.toString();

  @override
  Widget build(BuildContext context);
}

/// Transforms the whole stack (e.g. redirect to login when logged out).
/// This is the *only* mechanism that rewrites the stack — guards must be
/// pure: never call [StoreDelegate.push]/[StoreDelegate.pop] inside one.
typedef RouteGuard = List<StoreRoute> Function(BuildContext, List<StoreRoute>);

class StoreDelegate extends RouterDelegate<List<StoreRoute>>
    with ChangeNotifier, PopNavigatorRouterDelegateMixin<List<StoreRoute>> {
  StoreDelegate({required this.home, this.guards = const []}) {
    // Subscribe the ChangeNotifier to stack mutations exactly once; the
    // Consumer keeps its publisher edge until disposed, so every
    // `_stackSignal` write triggers a Router rebuild via [notifyListeners].
    consumer.track(() => _stackSignal.value);
  }

  // CONSUMER — bridges Signal notifications into Router rebuilds.
  late final consumer = Consumer(notifyListeners);

  // NOTIFIER — the canonical stack. Always post-guard: every mutation is
  // funnelled through [_commit], which runs [applyGuards] before storing.
  late final _stackSignal = Signal<List<StoreRoute>>([home]);

  /// Context captured during [build]; guards need it to read inherited
  /// state. Mutations before the first frame defer guarding to [build].
  BuildContext? _guardContext;
  bool _guardPending = false;

  final StoreRoute home;

  /// The only mechanism that rewrites the stack — every mutation (push, pop,
  /// system back, deep links) passes through [applyGuards] before it is
  /// stored, so [stack] is always the guarded configuration.
  final List<RouteGuard> guards;

  @override
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  // Stack API
  List<StoreRoute> get stack => _stackSignal.value;
  StoreRoute get current => stack.last;
  bool get canPop => stack.length > 1;

  /// The single funnel for stack changes: runs [applyGuards] and stores the
  /// result. When no [BuildContext] is available yet (pre-first-frame), the
  /// raw stack is stored and guarding is deferred to [build].
  void _commit(List<StoreRoute> next) {
    final context = _guardContext ?? navigatorKey.currentContext;
    if (context == null) {
      _guardPending = true;
      _stackSignal.value = next;
      return;
    }
    _guardPending = false;
    _stackSignal.value = applyGuards(context, next);
  }

  void push(StoreRoute route) {
    // `contains` uses identity (StoreRoute has no == override), so pushing the
    // exact same instance twice is a no-op — it would also collide page keys.
    if (stack.contains(route)) return;
    _commit([...stack, route]);
  }

  void pop() {
    if (!canPop) return;
    _commit(stack.sublist(0, stack.length - 1));
  }

  void replaceTop(StoreRoute route) {
    _commit(
      stack.isEmpty ? [route] : [...stack.sublist(0, stack.length - 1), route],
    );
  }

  void reset(StoreRoute route) => _commit([route]);

  void popToIndex(int index) {
    if (index < 0 || index >= stack.length - 1) return;
    _commit(stack.sublist(0, index + 1));
  }

  void popUntil(bool Function(StoreRoute) test) {
    final idx = stack.lastIndexWhere(test);
    if (idx <= 0) return;
    _commit(stack.sublist(0, idx + 1));
  }

  void popUntilType<T extends StoreRoute>() => popUntil((r) => r is T);

  // RouterDelegate
  @override
  List<StoreRoute> get currentConfiguration => stack;

  @override
  Future<void> setNewRoutePath(List<StoreRoute> configuration) async {
    _commit(configuration.isEmpty ? [home] : configuration);
  }

  /// Builds the widget for [route]. Defaults to the route itself — override
  /// in a subclass to wrap routes (providers, transitions, etc.).
  @protected
  Widget buildRoute(BuildContext context, StoreRoute route) => route;

  /// Runs every [RouteGuard] over the stack, in order.
  @protected
  List<StoreRoute> applyGuards(BuildContext context, List<StoreRoute> stack) {
    var result = stack;
    for (final guard in guards) {
      result = guard(context, result);
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    _guardContext = context;
    var effective = stack;
    if (_guardPending) {
      // A mutation landed before the first frame — guards could not run
      // without a context. Apply them for rendering now and persist the
      // guarded stack after the frame (mutating mid-build would notify
      // listeners while the Router is building).
      effective = applyGuards(context, stack);
      final guarded = effective;
      final raw = stack;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (identical(_stackSignal.peek, raw)) {
          _guardPending = false;
          _stackSignal.value = guarded;
        }
      });
    }

    final pages = <Page<void>>[
      for (final route in effective)
        ShopPage<void>(
          // ObjectKey gives each stack entry a stable identity: popping keeps
          // the surviving routes' keys (and their widget State) intact.
          key: ObjectKey(route),
          arguments: route,
          child: buildRoute(context, route),
        ),
    ];

    return Navigator(
      key: navigatorKey,
      pages: pages,
      onDidRemovePage: _onDidRemovePage,
    );
  }

  /// Syncs imperative pops (system back, predictive back) back into the
  /// delegate's stack. When *we* mutate the stack the route is already gone,
  /// so this becomes a no-op.
  void _onDidRemovePage(Page<dynamic> page) {
    final removed = page.arguments;
    if (removed is! StoreRoute) return;
    final current = _stackSignal.peek;
    final index = current.lastIndexWhere((r) => identical(r, removed));
    if (index < 0) return;
    _commit([...current]..removeAt(index));
  }

  @override
  void dispose() {
    _stackSignal.dispose();
    consumer.dispose();
    super.dispose();
  }
}
