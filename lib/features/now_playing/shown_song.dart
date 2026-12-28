import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/song_cover.dart';
import '../../data/database/app_database.dart';
import '../../data/song_note_providers.dart';
import '../../platform/artwork_cache.dart';
import '../../platform/models.dart' show isOpenedFile;
import 'now_playing_view_model.dart';

/// What Now playing draws of the current song. Each part keeps showing the song before it until the
/// new song's own is loaded, so that Next never shows a gap or the default cover in between. Only for
/// drawing: what acts on a song takes the id, which is the new song's from the start.
abstract class _ShownPart<T> extends Notifier<T?> {
  /// The part of the song [songId], loading or loaded.
  AsyncValue<T> partOf(int songId);

  @override
  T? build() {
    final songId = ref.watch(nowPlayingSongIdProvider);
    if (songId == null) return null;
    final part = partOf(songId);
    if (part.hasValue) return part.value;
    return part.hasError ? null : stateOrNull;
  }
}

/// For the title and the artist; null when nothing is known yet.
final shownSongProvider = NotifierProvider.autoDispose<ShownSong, Song?>(ShownSong.new);

class ShownSong extends _ShownPart<Song> {
  @override
  AsyncValue<Song> partOf(int songId) => ref.watch(songRowProvider(songId));
}

/// For the tags, which take longer to read than the title.
final shownDetailsProvider = NotifierProvider.autoDispose<ShownDetails, NowPlayingSong?>(
  ShownDetails.new,
);

class ShownDetails extends _ShownPart<NowPlayingSong> {
  @override
  AsyncValue<NowPlayingSong> partOf(int songId) => ref.watch(nowPlayingSongProvider(songId));
}

/// The big cover. The default cover comes only when it is certain that the song has none; a cover
/// that can't be loaded counts as none.
final shownCoverProvider = NotifierProvider.autoDispose<ShownCover, CoverArt?>(ShownCover.new);

class ShownCover extends _ShownPart<CoverArt> {
  @override
  AsyncValue<CoverArt> partOf(int songId) {
    final AsyncValue(:error, :stackTrace, value: song) = ref.watch(songRowProvider(songId));
    if (song == null) {
      return error == null ? const AsyncLoading() : AsyncError(error, stackTrace!);
    }
    // The shared cache gives null without music access; Home's banner says why.
    final artwork = ref.watch(
      artworkProvider((mediaStoreId: song.mediaStoreId, sizePx: nowPlayingArtworkPx)),
    );
    if (!artwork.hasValue && !artwork.hasError) return const AsyncLoading();
    return AsyncData(CoverArt(seedKey: '$songId', title: song.title, artworkBytes: artwork.value));
  }
}

/// The note on the current song, together with the song. [isLoading]: not known yet, and the song
/// before had one, so its place is kept but its words are not shown as this song's.
typedef ShownNote = ({Song? song, SongNote? note, bool isLoading});

final shownNoteProvider = NotifierProvider.autoDispose<ShownNoteNotifier, ShownNote>(
  ShownNoteNotifier.new,
);

class ShownNoteNotifier extends Notifier<ShownNote> {
  static const ShownNote _none = (song: null, note: null, isLoading: false);

  @override
  ShownNote build() {
    final songId = ref.watch(nowPlayingSongIdProvider);
    if (songId == null || isOpenedFile(songId)) return _none;
    final song = ref.watch(songRowProvider(songId));
    final note = ref.watch(songNoteProvider(songId));
    if (song.hasValue && note.hasValue) {
      return note.value == null ? _none : (song: song.value, note: note.value, isLoading: false);
    }
    if (song.hasError || note.hasError) return _none;
    final before = stateOrNull ?? _none;
    return (song: null, note: null, isLoading: before.isLoading || before.note != null);
  }
}
