import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What of the sound and the playback is written on its own, so that one can fail and not the others.
enum SoundSave {
  /// An output's equalizer and levelling.
  output,

  /// The effects that play.
  effects,

  /// What the sheet "EQ & FX" remembers besides them.
  effectsMemory,
  speedPitch,
  playback,
}

/// Which changes play but could not be saved, as on a full phone. The state counts the failures to
/// tell the user about: one for each run of failures, however many steps a drag has.
class SoundSaves extends Notifier<int> {
  final Set<SoundSave> _unsaved = {};
  final Set<SoundSave> _told = {};

  @override
  int build() => 0;

  /// The last write of [save] failed: the same value set again must be written too.
  bool isUnsaved(SoundSave save) => _unsaved.contains(save);

  /// All of [save] is on the disk. The next failure is told again.
  void worked(SoundSave save) {
    _unsaved.remove(save);
    _told.remove(save);
  }

  /// [tells] is false for what the app did by itself at the start, and where the caller tells.
  void failed(SoundSave save, Object error, {bool tells = true}) {
    debugPrint('Could not save the ${save.name}: $error');
    _unsaved.add(save);
    if (tells && _told.add(save) && ref.mounted) state++;
  }
}

final soundSavesProvider = NotifierProvider<SoundSaves, int>(SoundSaves.new);
