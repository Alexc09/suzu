import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart' show PlatformException;

import 'bridge/bridge.g.dart' as pg;
import 'sound_levels_service.dart';

/// [SoundLevelsService] backed by the Kotlin SoundLevelsBridge.
class PigeonSoundLevelsService implements SoundLevelsService {
  PigeonSoundLevelsService({pg.SoundLevelsHostApi? hostApi})
    : _hostApi = hostApi ?? pg.SoundLevelsHostApi() {
    pg.SoundLevelsEvents.setUp(_SoundLevelsReceiver(_levels.add));
  }

  final pg.SoundLevelsHostApi _hostApi;
  late final _levels = StreamController<List<double>>.broadcast(
    onListen: () => _tell(_hostApi.startSoundLevels),
    onCancel: () => _tell(_hostApi.stopSoundLevels),
  );

  @override
  late final Stream<List<double>> levels = _levels.stream;

  Future<void> _tell(Future<void> Function() call) async {
    try {
      await call();
    } on PlatformException catch (error) {
      // Only a picture depends on it; it then moves by itself.
      debugPrint('The sound levels: $error');
    }
  }

  void dispose() {
    pg.SoundLevelsEvents.setUp(null);
    if (_levels.hasListener) unawaited(_tell(_hostApi.stopSoundLevels));
    unawaited(_levels.close());
  }
}

class _SoundLevelsReceiver implements pg.SoundLevelsEvents {
  _SoundLevelsReceiver(this._onLevels);

  final void Function(List<double>) _onLevels;

  @override
  void onSoundLevels(Float64List levels) => _onLevels(levels);
}
