import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/now_playing/now_playing_page.dart';
import '../../features/now_playing/opening/now_playing_route.dart';

/// Knows if Now playing is open on the root navigator, also under a sheet or a page.
class NowPlayingObserver extends NavigatorObserver {
  final Set<NowPlayingRoute> _open = {};

  bool get isOpen => _open.isNotEmpty;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is NowPlayingRoute) _open.add(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _open.remove(route);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) => _open.remove(route);
}

final nowPlayingObserverProvider = Provider<NowPlayingObserver>((ref) => NowPlayingObserver());

/// Brings Now playing to the front. When it is open already, what covers it (the Queue, a sheet, a
/// menu) closes, so there is never a second one. A page that asks before it closes stays in front.
/// [startsInChords] counts only when it opens here; [chordsAskedProvider] is for the open one.
void showNowPlaying(
  NavigatorState navigator, {
  required bool isOpen,
  bool startsInChords = false,
}) {
  if (isOpen) {
    navigator.popUntil((route) => route is NowPlayingRoute || asksBeforeClosing(route));
  } else {
    unawaited(navigator.push(NowPlayingPage.route(startsInChords: startsInChords)));
  }
}

/// A page that can take Back for itself (to end its selection), but loses nothing when it closes.
mixin ClosesWithoutAsking<T> on Route<T> {}

/// Like the tag editor with changes. Now playing with its lyrics open also takes Back for itself,
/// but has nothing to ask.
bool asksBeforeClosing(Route<void> route) =>
    route is! NowPlayingRoute &&
    route is! ClosesWithoutAsking &&
    route.popDisposition == RoutePopDisposition.doNotPop;
