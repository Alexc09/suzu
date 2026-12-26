import 'package:flutter/services.dart' show PlatformException;

import 'effects_service.dart';
import 'last_value_stream.dart';
import 'models.dart';

/// In-memory [EffectsService]. Tests read [saved] and say what plays with [playSong].
class FakeEffectsService implements EffectsService {
  FakeEffectsService({this.effects = const SoundEffects()});

  SoundEffects effects;

  /// Every [save] call, in order.
  final List<SoundEffects> saved = [];
  final _isSongMono = LastValueStream(false);

  @override
  Future<SoundEffects> read() async => effects;

  @override
  Future<void> save(SoundEffects effects) async {
    saved.add(effects);
    this.effects = effects;
  }

  /// A full phone: [save] still plays, and [onDisk] stays as it was.
  bool isFull = false;

  /// What a restart would bring back.
  SoundEffects? onDisk;

  @override
  Future<void> whenSaved() async {
    if (isFull) throw PlatformException(code: 'IOException');
    onDisk = effects;
  }

  @override
  Stream<bool> get isSongMono => _isSongMono.stream;

  void playSong({required bool isMono}) => _isSongMono.add(isMono);

  void dispose() => _isSongMono.dispose();
}
