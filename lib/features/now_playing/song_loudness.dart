import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/app_localizations.dart';
import '../../data/providers.dart';
import '../../platform/models.dart';
import '../../platform/providers.dart';
import '../../shared/sound/sound_output_name.dart';
import 'now_playing_view_model.dart';

/// How loud a song is and what loudness levelling does to it, for Song info.
@immutable
class SongLoudness {
  const SongLoudness(this.levelled, {this.isUnmeasurable = false});

  /// The player's own answer.
  final LevelledSong levelled;

  /// The song was measured, but it is silent or too short to have a loudness.
  final bool isUnmeasurable;
}

/// Null when the phone can't read the song's file. Asks the player again while the sheet is open:
/// after a change of output, switch or target, a new measurement, and an edit of the song.
final songLoudnessProvider = FutureProvider.autoDispose.family<SongLoudness?, int>((
  ref,
  songId,
) async {
  final sound = ref.watch(soundServiceProvider);
  final changes = sound.levellingChanges.listen((_) => ref.invalidateSelf());
  ref.onDispose(() => unawaited(changes.cancel()));
  final queries = ref.watch(databaseProvider).analysisQueries;
  final song = (await ref.watch(nowPlayingSongProvider(songId).future)).song;
  final analysis = await queries.analysisFor(songId);
  try {
    final levelled = await sound.levelledSong(songId: songId, mediaStoreId: song.mediaStoreId);
    if (levelled == null) return null;
    return SongLoudness(
      levelled,
      isUnmeasurable:
          analysis != null && analysis.loudnessVersion > 0 && analysis.loudnessLufs == null,
    );
  } on PlatformException catch (error) {
    // Song info leaves the row out; the rest of the sheet still helps.
    debugPrint('Loudness of song $songId not read: $error');
    return null;
  }
});

/// The Loudness row's words: "−22.5 LUFS, played 8.5 dB louder" and the sentences under it.
extension SongLoudnessWording on SongLoudness {
  /// U+2212, the minus sign the design uses, not a hyphen.
  static const String _minusSign = '−';

  /// Levels show one decimal, so a smaller difference counts as none.
  static const double _zeroBelow = 0.05;

  String value(AppLocalizations l10n) {
    if (levelled.origin == LoudnessOrigin.assumed) {
      return isUnmeasurable ? l10n.songInfoLoudnessCantMeasure : l10n.songInfoLoudnessNotMeasured;
    }
    final loudness = _number(l10n, levelled.loudnessLufs);
    final change = _number(l10n, levelled.gainDb.abs());
    return switch (_signOf(levelled.gainDb)) {
      > 0 => l10n.songInfoLoudnessLouder(loudness, change),
      < 0 => l10n.songInfoLoudnessQuieter(loudness, change),
      _ => l10n.songInfoLoudnessUnchanged(loudness),
    };
  }

  List<String> notes(AppLocalizations l10n) => [
    if (levelled.origin == LoudnessOrigin.assumed)
      isUnmeasurable ? l10n.songInfoLoudnessTooQuiet : l10n.songInfoLoudnessMeasuredLater,
    if (!levelled.isLevellingOn)
      l10n.songInfoLoudnessOff(soundOutputName(l10n, levelled.outputKind, levelled.outputName))
    else if (levelled.origin == LoudnessOrigin.assumed)
      _assumedNote(l10n)
    else
      ?_targetNote(l10n),
    if (levelled.isFromNextStart) l10n.songInfoLoudnessNextStart,
    if (levelled.origin == LoudnessOrigin.tag) l10n.songInfoLoudnessFromTag,
  ];

  String _assumedNote(AppLocalizations l10n) {
    final loudness = _number(l10n, levelled.loudnessLufs);
    final change = _number(l10n, levelled.gainDb.abs());
    return switch (_signOf(levelled.gainDb)) {
      > 0 => l10n.songInfoLoudnessAssumedLouder(change, loudness),
      < 0 => l10n.songInfoLoudnessAssumedQuieter(change, loudness),
      _ => l10n.songInfoLoudnessAssumedUnchanged,
    };
  }

  String? _targetNote(AppLocalizations l10n) {
    // A gain that stops short of the target stopped at its limit.
    final limit = _number(l10n, levelled.gainDb.abs());
    final missing = _number(l10n, levelled.missingDb.abs());
    final target = _number(l10n, levelled.targetLufs);
    return switch (_signOf(levelled.missingDb)) {
      > 0 => l10n.songInfoLoudnessStaysSofter(limit, missing, target),
      < 0 => l10n.songInfoLoudnessStaysLouder(limit, missing, target),
      _ => _signOf(levelled.gainDb) == 0 ? l10n.songInfoLoudnessOnTarget : null,
    };
  }

  static int _signOf(double db) => db.abs() < _zeroBelow ? 0 : db.sign.toInt();

  /// "−22.5", "10".
  static String _number(AppLocalizations l10n, double value) {
    final digits = NumberFormat('0.#', l10n.localeName).format(value.abs());
    return value < 0 ? '$_minusSign$digits' : digits;
  }
}
