import 'package:material_ui/material_ui.dart';

/// Tracks the topmost route name. Needed because `ModalRoute.of(navigatorContext)`
/// returns the navigator's parent route, not the topmost pushed route.
class RouteTracker extends NavigatorObserver {
  static final RouteTracker instance = RouteTracker();

  final List<Route> _stack = [];

  String? get currentRouteName =>
      _stack.isNotEmpty ? _stack.last.settings.name : null;

  @override
  void didPush(Route route, Route? previousRoute) {
    _stack.add(route);
    print('[route] push ${route.settings.name} (depth=${_stack.length})');
  }

  @override
  void didPop(Route route, Route? previousRoute) {
    _stack.remove(route);
    print('[route] pop ${route.settings.name} (depth=${_stack.length})');
  }

  @override
  void didRemove(Route route, Route? previousRoute) {
    _stack.remove(route);
    print('[route] remove ${route.settings.name} (depth=${_stack.length})');
  }

  @override
  void didReplace({Route? newRoute, Route? oldRoute}) {
    final idx = oldRoute != null ? _stack.indexOf(oldRoute) : -1;
    if (idx >= 0 && newRoute != null) {
      _stack[idx] = newRoute;
    } else if (newRoute != null) {
      _stack.add(newRoute);
    }
  }
}