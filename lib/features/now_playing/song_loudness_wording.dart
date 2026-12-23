import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/app_localizations.dart';
import '../../platform/models.dart';
import '../../shared/sound/sound_output_name.dart';
import '../../shared/sound/sound_target_name.dart';

/// A sentence and its parts that show bold, in the order they come in it.
@immutable
class LoudnessSentence {
  const LoudnessSentence(this.text, [this.strongParts = const []]);

  final String text;
  final List<String> strongParts;
}

/// The words of Song info's Loudness card. They speak only of loudness levelling: the equalizer
/// and the effects change the volume too.
class SongLoudnessWording {
  const SongLoudnessWording(this._l10n, this._song, {required this.targetsLufs});

  final AppLocalizations _l10n;
  final LevelledSong _song;

  /// Tuning's targets (Quiet, Normal, Loud), which give the target its name.
  final List<double> targetsLufs;

  /// U+2212, the minus sign the design uses, not a hyphen.
  static const String _minusSign = '−';

  /// Levels show one decimal, so a smaller difference counts as none.
  static const double _zeroBelow = 0.05;

  static bool isNone(double db) => db.abs() < _zeroBelow;

  /// "−22.5 LUFS", "Not measured yet", "Can’t be measured".
  String get value => switch (_song.origin) {
    LoudnessOrigin.tag ||
    LoudnessOrigin.measured => _l10n.songInfoLoudnessValue(_lufs(_song.loudnessLufs)),
    LoudnessOrigin.notMeasuredYet => _l10n.songInfoLoudnessNotMeasured,
    LoudnessOrigin.cantBeMeasured => _l10n.songInfoLoudnessCantMeasure,
  };

  LoudnessSentence get sentence => _song.isLoudnessKnown ? _known() : _unknown();

  /// "This starts the next time you play the song."
  String? get nextStartNote => _isFromNextStart ? _l10n.songInfoLoudnessNextStart : null;

  /// The sentence speaks of one gain for the whole song; softening adds to it.
  String? get softeningNote => _song.isSofteningOn ? _l10n.songInfoLoudnessSoftening : null;

  String get scaleKeyAfter =>
      _isFromNextStart ? _l10n.songInfoLoudnessKeyAfterNextStart : _l10n.songInfoLoudnessKeyAfter;

  /// What LUFS is, when the card shows the word.
  String? get unitNote => _song.isLoudnessKnown || _hasChange ? _l10n.songInfoLoudnessUnit : null;

  bool get _hasChange => _song.isLevellingOn && !isNone(_song.gainDb);

  bool get _isFromNextStart => _song.isLoudnessKnown && _song.isFromNextStart;

  String get _output => soundOutputName(_l10n, _song.outputKind, _song.outputName);

  LoudnessSentence _known() {
    if (!_song.isLevellingOn) return LoudnessSentence(_l10n.songInfoLoudnessOff(_output));
    if (isNone(_song.gainDb)) return LoudnessSentence(_l10n.songInfoLoudnessOnTarget(_target));
    final change = _difference(_song.gainDb);
    final when = _isFromNextStart ? 'later' : 'now';
    if (isNone(_song.missingDb)) {
      return LoudnessSentence(_l10n.songInfoLoudnessReaches(when, change, _output, _target), [
        change,
      ]);
    }
    // Missing 3.5 dB: the song stays 3.5 dB quieter than the target.
    final missing = _difference(-_song.missingDb);
    return LoudnessSentence(
      _song.gainDb > 0
          ? _l10n.songInfoLoudnessMostAdded(when, change, _output, missing, _target)
          : _l10n.songInfoLoudnessMostTaken(when, change, _output, missing, _target),
      [change, missing],
    );
  }

  LoudnessSentence _unknown() {
    final why = _song.origin == LoudnessOrigin.cantBeMeasured ? 'failed' : 'later';
    if (!_song.isLevellingOn) {
      return LoudnessSentence(_l10n.songInfoLoudnessUnknownOff(why, _output));
    }
    if (isNone(_song.gainDb)) return LoudnessSentence(_l10n.songInfoLoudnessUnknownUnchanged(why));
    final change = _difference(_song.gainDb);
    return LoudnessSentence(
      _l10n.songInfoLoudnessUnknownChanged(why, change, _lufs(_song.loudnessLufs)),
      [change],
    );
  }

  /// "your target of −14 LUFS (Normal)".
  String get _target {
    final lufs = _lufs(_song.targetLufs);
    final index = targetsLufs.indexOf(_song.targetLufs);
    return index < 0
        ? _l10n.songInfoLoudnessTargetUnnamed(lufs)
        : _l10n.songInfoLoudnessTarget(lufs, soundTargetName(_l10n, index));
  }

  /// "8.5 dB louder", "4 dB quieter".
  String _difference(double db) => db > 0
      ? _l10n.songInfoLoudnessDbLouder(_number(db))
      : _l10n.songInfoLoudnessDbQuieter(_number(db));

  /// "−22.5", "+9", and "0" also for −0.04.
  String _lufs(double value) {
    final digits = _number(value);
    if (digits == _number(0)) return digits;
    return value < 0 ? '$_minusSign$digits' : '+$digits';
  }

  /// One decimal, dropped when it is .0, with no sign.
  String _number(double value) => NumberFormat('0.#', _l10n.localeName).format(value.abs());
}
