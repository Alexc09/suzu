import 'package:flutter/services.dart';

/// Hides the phone's own bars (time, battery, navigation) while a page fills the whole screen.
abstract interface class SystemBarsService {
  /// A swipe from the edge shows them for a moment.
  Future<void> hide();

  /// As they are when the app starts.
  Future<void> show();
}

class FlutterSystemBarsService implements SystemBarsService {
  const FlutterSystemBarsService();

  @override
  Future<void> hide() => SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  /// Not `edgeToEdge`: on Android 14 and older it would also lay the app under the navigation bar,
  /// where it is not at the start. `manual` with both bars gives the flags a Flutter activity starts
  /// with (`PlatformPlugin.DEFAULT_SYSTEM_UI`), and shows both again on an iPhone.
  @override
  Future<void> show() =>
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: SystemUiOverlay.values);
}
