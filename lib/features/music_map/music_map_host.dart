import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the music map needs from other features, filled in by the app.
abstract interface class MusicMapHost {
  /// "Turn on song analysis": the AI features go on, and the analysis starts, also for a user who
  /// chose "Not now" for it.
  Future<void> turnOnAnalysis();
}

/// Fails loudly until the app wires the real host.
class UnwiredMusicMapHost implements MusicMapHost {
  const UnwiredMusicMapHost();

  @override
  Future<void> turnOnAnalysis() async =>
      throw StateError('musicMapHostProvider is not wired: override it in lib/app.');
}

final musicMapHostProvider = Provider<MusicMapHost>((ref) => const UnwiredMusicMapHost());
