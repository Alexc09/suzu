import 'package:flutter/widgets.dart';

/// Tells when the user leaves the page around it: it closes, another page of its navigator or a page
/// over the whole screen covers it, or another tab is chosen. Sheets and menus do not count.
class PageLeaveListener extends StatefulWidget {
  const PageLeaveListener({super.key, required this.onLeave, required this.child});

  /// May be called more than once.
  final VoidCallback onLeave;
  final Widget child;

  @override
  State<PageLeaveListener> createState() => _PageLeaveListenerState();
}

class _PageLeaveListenerState extends State<PageLeaveListener> {
  Animation<double>? _page;
  Animation<double>? _coveringPage;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route?.animation != _page || route?.secondaryAnimation != _coveringPage) {
      _stopListening();
      _page = route?.animation?..addStatusListener(_onPage);
      _coveringPage = route?.secondaryAnimation?..addStatusListener(_onCoveringPage);
    }
    // The shell stops the tickers of a tab that does not show, and of everything under a page that
    // covers the screen.
    if (!TickerMode.valuesOf(context).enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onLeave();
      });
    }
  }

  void _onPage(AnimationStatus status) {
    if (!status.isForwardOrCompleted) widget.onLeave();
  }

  void _onCoveringPage(AnimationStatus status) {
    if (status.isForwardOrCompleted) widget.onLeave();
  }

  void _stopListening() {
    _page?.removeStatusListener(_onPage);
    _coveringPage?.removeStatusListener(_onCoveringPage);
  }

  @override
  void dispose() {
    _stopListening();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
