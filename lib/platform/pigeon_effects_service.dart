import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart' show PlatformException;

import 'bridge/bridge.g.dart' as pg;
import 'effects_service.dart';
import 'last_value_stream.dart';
import 'models.dart';

/// [EffectsService] backed by the Kotlin EffectsBridge.
class PigeonEffectsService implements EffectsService {
  PigeonEffectsService({pg.EffectsHostApi? hostApi}) : _hostApi = hostApi ?? pg.EffectsHostApi() {
    pg.EffectsEvents.setUp(_EffectsEventsReceiver(_onMono));
    unawaited(_askMono());
  }

  final pg.EffectsHostApi _hostApi;
  final _isSongMono = LastValueStream(false);
  bool _hasNews = false;
  bool _isDisposed = false;

  @override
  Future<SoundEffects> read() async => _fromBridge(await _hostApi.getSoundEffects());

  @override
  Future<void> save(SoundEffects effects) => _hostApi.setSoundEffects(_toBridge(effects));

  @override
  Future<void> whenSaved() => _hostApi.whenSoundEffectsSaved();

  @override
  Stream<bool> get isSongMono => _isSongMono.stream;

  void _onMono(bool isMono) {
    _hasNews = true;
    _isSongMono.add(isMono);
  }

  Future<void> _askMono() async {
    try {
      final isMono = await _hostApi.isSongMono();
      // An event that came meanwhile is newer than this answer.
      if (!_hasNews && !_isDisposed) _isSongMono.add(isMono);
    } on PlatformException catch (error) {
      // Only a hint on the screen depends on it, and the next song sends it again.
      debugPrint('Whether the song is mono is not known: $error');
    }
  }

  void dispose() {
    _isDisposed = true;
    pg.EffectsEvents.setUp(null);
    _isSongMono.dispose();
  }
}

class _EffectsEventsReceiver implements pg.EffectsEvents {
  _EffectsEventsReceiver(this._onMono);

  final void Function(bool) _onMono;

  @override
  void onSongMonoChanged(bool isMono) => _onMono(isMono);
}

SoundEffects _fromBridge(pg.SoundEffects effects) => SoundEffects(
  isOn: effects.isOn,
  reverb: effects.reverb,
  room: switch (effects.room) {
    pg.ReverbRoom.smallRoom => ReverbRoom.smallRoom,
    pg.ReverbRoom.stage => ReverbRoom.stage,
    pg.ReverbRoom.hall => ReverbRoom.hall,
  },
  delay: effects.delay,
  chorus: effects.chorus,
  flanger: effects.flanger,
  lowerVocals: effects.lowerVocals,
  stereoWidth: effects.stereoWidth,
  lofi: effects.lofi,
  compressor: effects.compressor,
  eightD: effects.eightD,
  filter: effects.filter,
  phaser: effects.phaser,
  settings: {
    for (final MapEntry(:key, :value) in effects.settings.entries)
      if (_settingsByName.containsKey(key)) _settingsByName[key]!: value,
  },
);

/// A name from a newer app is dropped.
final _settingsByName = EffectSetting.values.asNameMap();

pg.SoundEffects _toBridge(SoundEffects effects) => pg.SoundEffects(
  isOn: effects.isOn,
  reverb: effects.reverb,
  room: switch (effects.room) {
    ReverbRoom.smallRoom => pg.ReverbRoom.smallRoom,
    ReverbRoom.stage => pg.ReverbRoom.stage,
    ReverbRoom.hall => pg.ReverbRoom.hall,
  },
  delay: effects.delay,
  chorus: effects.chorus,
  flanger: effects.flanger,
  lowerVocals: effects.lowerVocals,
  stereoWidth: effects.stereoWidth,
  lofi: effects.lofi,
  compressor: effects.compressor,
  eightD: effects.eightD,
  filter: effects.filter,
  phaser: effects.phaser,
  settings: {for (final MapEntry(:key, :value) in effects.settings.entries) key.name: value},
);
