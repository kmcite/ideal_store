import 'package:flutter/widgets.dart';

import '../utils/app_router.dart';
import '../utils/core.dart';
import 'routes.dart';

export '../utils/app_router.dart' show RouteGuard, StoreDelegate, StoreRoute;
export 'routes.dart';

/// URL <-> stack codec.
///
/// Only the top of the stack maps to a path — intermediate entries have no
/// URL representation. On restore, detail routes are pushed on top of
/// [HomeRoute], which matches how the app navigates in practice.
class StoreRouteParser extends RouteInformationParser<List<StoreRoute>> {
  const StoreRouteParser();

  @override
  Future<List<StoreRoute>> parseRouteInformation(
    RouteInformation routeInformation,
  ) async {
    final segments = routeInformation.uri.pathSegments
        .where((s) => s.isNotEmpty)
        .toList();
    const home = HomeRoute();
    if (segments.isEmpty) return const [home];

    return switch (segments) {
      ['products', 'new'] => [home, const AddProductRoute()],
      ['products', final id, ...] => [home, ProductDetailRoute(productId: id)],
      ['customers', 'new'] => [home, const AddCustomerRoute()],
      ['bulks', 'new'] => [home, const PlaceBulkRoute()],
      ['bulks', final id, 'edit'] => [home, EditBulkRoute(bulkId: id)],
      ['bulks', final id, 'receive'] => [home, ReceiveBulkRoute(bulkId: id)],
      ['bulks', final id, ...] => [home, BulkDetailRoute(bulkId: id)],
      ['profile'] => [home, const ProfileRoute()],
      ['settings'] => [home, const SettingsRoute()],
      _ => const [home],
    };
  }

  @override
  RouteInformation? restoreRouteInformation(List<StoreRoute> configuration) {
    final top = configuration.isEmpty ? null : configuration.last;
    final path = switch (top) {
      AddProductRoute() => '/products/new',
      ProductDetailRoute(:final productId) => '/products/$productId',
      AddCustomerRoute() => '/customers/new',
      PlaceBulkRoute() => '/bulks/new',
      EditBulkRoute(:final bulkId) => '/bulks/$bulkId/edit',
      ReceiveBulkRoute(:final bulkId) => '/bulks/$bulkId/receive',
      BulkDetailRoute(:final bulkId) => '/bulks/$bulkId',
      ProfileRoute() => '/profile',
      SettingsRoute() => '/settings',
      _ => '/',
    };
    return RouteInformation(uri: Uri(path: path));
  }
}

/// A [RouterConfig] for the store's route stack.
///
/// [RouterConfig] for `MaterialApp.router` plus imperative navigation
/// ([push], [pop], …) on the same object. Declare [home] and [guards] in the
/// factory; [StoreDelegate] is internal ([delegate] if you need it). URL
/// plumbing is pre-wired: [StoreRouteParser], platform provider at `/`, root
/// back-button dispatcher. App entry: [storeRouter].
class StoreRouter extends RouterConfig<List<StoreRoute>> {
  StoreRouter._({
    required this.delegate,
    RouteInformationParser<List<StoreRoute>>? routeInformationParser,
    RouteInformationProvider? routeInformationProvider,
    BackButtonDispatcher? backButtonDispatcher,
  }) : super(
         routerDelegate: delegate,
         routeInformationProvider:
             routeInformationProvider ??
             PlatformRouteInformationProvider(
               initialRouteInformation: RouteInformation(uri: Uri(path: '/')),
             ),
         routeInformationParser:
             routeInformationParser ?? const StoreRouteParser(),
         backButtonDispatcher:
             backButtonDispatcher ?? RootBackButtonDispatcher(),
       );

  /// Imperative navigation stack. Prefer [push], [pop], … on [StoreRouter].
  final StoreDelegate delegate;

  List<StoreRoute> get stack => delegate.stack;

  StoreRoute get current => delegate.current;

  bool get canPop => delegate.canPop;

  void push(StoreRoute route) => delegate.push(route);

  void pop() => delegate.pop();

  void replaceTop(StoreRoute route) => delegate.replaceTop(route);

  void reset(StoreRoute route) => delegate.reset(route);

  void popToIndex(int index) => delegate.popToIndex(index);

  void popUntil(bool Function(StoreRoute) test) => delegate.popUntil(test);

  void popUntilType<T extends StoreRoute>() => delegate.popUntilType<T>();

  /// Creates the config; the [StoreDelegate] is an internal detail.
  factory StoreRouter({
    required StoreRoute home,
    List<RouteGuard> guards = const [],
    RouteInformationParser<List<StoreRoute>>? routeInformationParser,
    RouteInformationProvider? routeInformationProvider,
    BackButtonDispatcher? backButtonDispatcher,
  }) => StoreRouter._(
    delegate: StoreDelegate(home: home, guards: guards),
    routeInformationParser: routeInformationParser,
    routeInformationProvider: routeInformationProvider,
    backButtonDispatcher: backButtonDispatcher,
  );
}

/// App router: pass to `MaterialApp.router(routerConfig: storeRouter())` and
/// use the same value for imperative navigation (`storeRouter().push`, …).
final storeRouter = computed(
  () => StoreRouter(
    home: const HomeRoute(),
    guards: const [],
    routeInformationParser: StoreRouteParser(),
  ),
);
