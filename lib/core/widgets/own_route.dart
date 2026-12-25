import 'package:flutter/widgets.dart';

/// Closes the sheet or page that [context] is in, with [result], and never the one below. After an
/// `await` it may be closing already (a second tap, Back, a drag); then this does nothing.
void closeOwnRoute<T>(BuildContext context, [T? result]) {
  if (ModalRoute.of(context)?.isCurrent ?? false) Navigator.of(context).pop(result);
}

/// As [closeOwnRoute], also from below another page, which stays: for a sheet or page whose work ends
/// while the player's notification has opened Now playing above it.
void takeOutOwnRoute<T>(BuildContext context, [T? result]) {
  final own = ModalRoute.of(context);
  if (own == null || !own.isActive) return;
  final navigator = Navigator.of(context);
  own.isCurrent ? navigator.pop(result) : navigator.removeRoute(own, result);
}

/// As [closeOwnRoute], but also closes what lies above: for a page whose work is done while its own
/// question ("Discard your changes?") is open. That question then has nothing left to ask.
void closeOwnRouteAndAbove<T>(BuildContext context, [T? result]) {
  final own = ModalRoute.of(context);
  if (own == null || !own.isActive) return;
  Navigator.of(context)
    ..popUntil((route) => route == own)
    ..pop(result);
}

/// For a sheet or page with buttons that work for a moment before it closes: one tap at a time.
mixin OneActionAtATime<T extends StatefulWidget> on State<T> {
  bool _isActionRunning = false;

  /// Runs [action], or nothing while an earlier one still runs. After a failure the next tap counts
  /// again.
  Future<void> runAlone(Future<void> Function() action) async {
    if (_isActionRunning) return;
    _isActionRunning = true;
    try {
      await action();
    } finally {
      _isActionRunning = false;
    }
  }
}
