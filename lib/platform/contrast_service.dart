/// Android's "High contrast text" setting.
abstract interface class ContrastService {
  /// The setting now, then every change.
  Stream<bool> watchHighContrastText();
}
