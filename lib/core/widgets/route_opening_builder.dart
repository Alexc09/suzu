import 'package:flutter/material.dart';

/// Builds its child with whether the page it is on is still coming in, once more when it has come
/// in, and never again for its route (going back does not count as opening). False without a route.
class RouteOpeningBuilder extends StatefulWidget {
  const RouteOpeningBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, bool isOpening) builder;

  @override
  State<RouteOpeningBuilder> createState() => _RouteOpeningBuilderState();
}

class _RouteOpeningBuilderState extends State<RouteOpeningBuilder> {
  ModalRoute<Object?>? _route;
  bool _isOpening = true;

  /// A route measured off screen first (for a flying cover) says "completed" for that one frame.
  bool get _hasOpened {
    final route = _route;
    final animation = route?.animation;
    return route == null || animation == null || (animation.isCompleted && !route.offstage);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isOpening) return;
    final route = ModalRoute.of(context);
    if (route != _route) {
      _route?.animation?.removeStatusListener(_onStatus);
      _route = route;
      route?.animation?.addStatusListener(_onStatus);
    }
    if (_hasOpened) _stopFollowing();
  }

  void _onStatus(AnimationStatus _) {
    if (_hasOpened) setState(_stopFollowing);
  }

  void _stopFollowing() {
    _route?.animation?.removeStatusListener(_onStatus);
    _isOpening = false;
  }

  @override
  void dispose() {
    _route?.animation?.removeStatusListener(_onStatus);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _isOpening);
}
