import 'package:flutter/widgets.dart';

/// Watches one tab's navigator: when a page is pushed, popped, removed or replaced there, the
/// page selection started on is no longer the one showing, so selection mode ends. Menus and
/// sheets (popup routes) don't count: they leave the page in place.
class LeaveSelectionObserver extends NavigatorObserver {
  LeaveSelectionObserver(this._leaveSelection);

  final VoidCallback _leaveSelection;

  void _onPageChange(Route<dynamic>? route) {
    if (route is PageRoute) _leaveSelection();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => _onPageChange(route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _onPageChange(route);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) => _onPageChange(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _onPageChange(newRoute ?? oldRoute);
}
