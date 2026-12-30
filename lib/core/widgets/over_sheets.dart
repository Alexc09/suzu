import 'package:flutter/material.dart';

import '../glass/glass_scope.dart';

/// Put once around the app's top navigator, inside the `GlassHost`: a place over every page and sheet,
/// for messages over a sheet.
///
/// [child] has a [GlassScope] of its own, so the glass out here has the sheet behind it. Glass of one scope
/// doesn't see its neighbours: a message in the sheet's scope showed the page under the sheet instead.
class OverSheets extends StatefulWidget {
  const OverSheets({super.key, required this.child});

  final Widget child;

  /// Where to insert what lies over the sheets. Without an [OverSheets] it is the top navigator's overlay.
  static OverlayState overlayOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_OverSheetsLink>()?.overlay.currentState ??
      Overlay.of(context, rootOverlay: true);

  @override
  State<OverSheets> createState() => _OverSheetsState();
}

class _OverSheetsState extends State<OverSheets> {
  final _overlay = GlobalKey<OverlayState>();

  @override
  Widget build(BuildContext context) => _OverSheetsLink(
    overlay: _overlay,
    child: Stack(
      fit: StackFit.expand,
      children: [
        GlassScope(child: widget.child),
        Overlay(key: _overlay),
      ],
    ),
  );
}

class _OverSheetsLink extends InheritedWidget {
  const _OverSheetsLink({required this.overlay, required super.child});

  final GlobalKey<OverlayState> overlay;

  @override
  bool updateShouldNotify(_OverSheetsLink oldWidget) => overlay != oldWidget.overlay;
}
