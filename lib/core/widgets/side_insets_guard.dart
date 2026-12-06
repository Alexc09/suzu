import 'package:flutter/material.dart';

/// Keeps every screen clear of the system bars and camera cutout at the sides. In landscape
/// Android puts the navigation bar (and the cutout) at the left or right; the app draws edge to
/// edge, so without this the Home analysis bar and lists ran under it. The strip behind the bar
/// gets the page colour. Top and bottom insets stay with each screen (its bars and lists pad
/// themselves). The theme's page transition puts it around every page, so routes over the pages
/// (sheets, menus) still reach the screen edges.
class SideInsetsGuard extends StatelessWidget {
  const SideInsetsGuard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).colorScheme.surface,
    child: SafeArea(top: false, bottom: false, child: child),
  );
}
