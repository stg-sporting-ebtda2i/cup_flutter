
import 'package:material_ui/material_ui.dart';

/// Tracks whether an `ActiveMatchScreen` route is currently on the stack.
/// Used to prevent duplicate pushes when sync fires repeatedly.
class ActiveMatchObserver extends NavigatorObserver {
  bool _isActiveMatchOnStack = false;

  bool get isActiveMatchOnStack => _isActiveMatchOnStack;

  @override
  void didPush(Route route, Route? previousRoute) {
    super.didPush(route, previousRoute);
    debugPrint('[observer] push ${route.settings.name}');
    if (route.settings.name == '/home/activeMatch') {
      _isActiveMatchOnStack = true;
    }
  }

  @override
  void didPop(Route route, Route? previousRoute) {
    super.didPop(route, previousRoute);
    debugPrint('[observer] pop ${route.settings.name}');
    if (route.settings.name == '/home/activeMatch') {
      _isActiveMatchOnStack = false;
    }
  }

  @override
  void didRemove(Route route, Route? previousRoute) {
    super.didRemove(route, previousRoute);
    if (route.settings.name == '/home/activeMatch') {
      _isActiveMatchOnStack = false;
    }
  }

  @override
  void didReplace({Route? newRoute, Route? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    if (oldRoute?.settings.name == '/home/activeMatch') {
      _isActiveMatchOnStack = newRoute?.settings.name == '/home/activeMatch';
    } else if (newRoute?.settings.name == '/home/activeMatch') {
      _isActiveMatchOnStack = true;
    }
  }
}