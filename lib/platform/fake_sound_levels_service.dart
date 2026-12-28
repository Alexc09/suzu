import 'dart:async';

import 'sound_levels_service.dart';

/// A [SoundLevelsService] whose levels a test sends with [send]. [isWatched] says whether the sound
/// would be measured now.
class FakeSoundLevelsService implements SoundLevelsService {
  final _levels = StreamController<List<double>>.broadcast(sync: true);

  @override
  late final Stream<List<double>> levels = _levels.stream;

  bool get isWatched => _levels.hasListener;

  void send(List<double> levels) => _levels.add(levels);
}
