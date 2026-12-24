import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/music_map/map_kind.dart';
import '../../data/queries/library_song.dart';

/// What the music map needs from other features, filled in by the app.
abstract interface class MusicMapHost {
  /// "Turn on song analysis": the AI features go on, and the analysis starts, also for a user who
  /// chose "Not now" for it.
  Future<void> turnOnAnalysis();

  /// Plays [songIds], the songs of the neighbourhood [kind], as a list "Playing from" leads back to.
  void playKind(MapKind kind, List<int> songIds, {int startIndex = 0});

  /// Plays the song [songId] of the neighbourhood [kind], then songs that sound like it, also from
  /// other neighbourhoods. "Playing from" leads back to [kind].
  void playSong(MapKind kind, int songId);

  /// Plays the songs under "Not on the map yet".
  void playNotOnMap(List<int> songIds, {required int startIndex});

  /// Pauses the song that is playing, or plays it on.
  void togglePlaying();

  /// The ⋮ menu of a song in the list. [rowContext] is the row's: a delete puts its Undo there.
  void showSongMenu(BuildContext rowContext, WidgetRef ref, LibrarySong song);
}

/// Fails loudly until the app wires the real host.
class UnwiredMusicMapHost implements MusicMapHost {
  const UnwiredMusicMapHost();

  @override
  Future<void> turnOnAnalysis() async => _fail();

  @override
  void playKind(MapKind kind, List<int> songIds, {int startIndex = 0}) => _fail();

  @override
  void playSong(MapKind kind, int songId) => _fail();

  @override
  void playNotOnMap(List<int> songIds, {required int startIndex}) => _fail();

  @override
  void togglePlaying() => _fail();

  @override
  void showSongMenu(BuildContext rowContext, WidgetRef ref, LibrarySong song) => _fail();

  static Never _fail() =>
      throw StateError('musicMapHostProvider is not wired: override it in lib/app.');
}

final musicMapHostProvider = Provider<MusicMapHost>((ref) => const UnwiredMusicMapHost());
