import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Status bar and gesture-bar icons that read on a background of [background] brightness: dark
/// icons on a light screen, light icons on a dark one. The bars
/// themselves are see-through.
SystemUiOverlayStyle statusBarStyleOver(Brightness background) {
  final iconBrightness = background == Brightness.light ? Brightness.dark : Brightness.light;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: iconBrightness,
    statusBarBrightness: background,
    systemNavigationBarColor: Colors.transparent,
    // Android would lay a grey strip under the gesture bar or the three buttons.
    systemNavigationBarContrastEnforced: false,
    systemStatusBarContrastEnforced: false,
    systemNavigationBarIconBrightness: iconBrightness,
  );
}

/// The app-wide status bar style, from the theme. Flutter only sends a style that some widget
/// asks for, so without this the light icons of Now playing's Blurred cover style stayed on every
/// screen after it (design review C01). Pages with their own style (an app bar, the blurred
/// cover) still win, as they sit above this one.
class AppStatusBarStyle extends StatelessWidget {
  const AppStatusBarStyle({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: statusBarStyleOver(Theme.of(context).brightness),
    child: child,
  );
}
