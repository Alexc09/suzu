/// Names of the pushed views every main tab can open from its top bar (spec §3). The app maps
/// them to pages in `lib/app/routes.dart`; features push them by name so they need no app import.
abstract final class ShellRoutes {
  static const String settings = '/settings';
  static const String search = '/search';
  static const String stats = '/stats';
}
