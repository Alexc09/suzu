import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether the AI features are on (the AI master switch, spec §6.1). Every screen that hides AI parts
/// reads this one provider. `lib/app` overrides it with the saved app setting; the default
/// (on) matches the app's first-start setting and keeps widget tests simple.
final aiEnabledProvider = Provider<bool>((ref) => true);
