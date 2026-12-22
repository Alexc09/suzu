import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../platform/models.dart';
import '../../platform/providers.dart';
import 'now_playing_view_model.dart';

/// A song shorter than one analysis window (about 2 s) can't be analysed at all, so when the
/// analysis of a song this short failed, its length is the reason.
const Duration _tooShortToAnalyse = Duration(milliseconds: 2500);

/// How loud a song is and what loudness levelling does to it, for Song info. Null when the phone
/// can't read the song's file.
///
/// Asks the player again while the sheet is open: after a change of output, switch or target, when
/// this song is measured, and when its file changed. Not for other songs: each answer reads the
/// file's tags.
final songLoudnessProvider = FutureProvider.autoDispose.family<LevelledSong?, int>((
  ref,
  songId,
) async {
  final sound = ref.watch(soundServiceProvider);
  final file = await ref.watch(
    nowPlayingSongProvider(songId).selectAsync(
      (details) => (
        mediaStoreId: details.song.mediaStoreId,
        dateModifiedSec: details.song.dateModifiedSec,
        durationMs: details.song.durationMs,
      ),
    ),
  );
  if (!ref.mounted) return null;
  final changes = sound.levellingChanges.listen((mediaStoreId) {
    if (mediaStoreId == null || mediaStoreId == file.mediaStoreId) ref.invalidateSelf();
  });
  ref.onDispose(() => unawaited(changes.cancel()));
  try {
    final song = await sound.levelledSong(songId: songId, mediaStoreId: file.mediaStoreId);
    final isTooShort = file.durationMs < _tooShortToAnalyse.inMilliseconds;
    return song?.origin == LoudnessOrigin.analysisFailed && isTooShort
        ? song?.copyWith(origin: LoudnessOrigin.silentOrTooShort)
        : song;
  } on PlatformException catch (error) {
    // Song info leaves the card out; the rest of the sheet still helps.
    debugPrint('Loudness of song $songId not read: $error');
    return null;
  }
});
