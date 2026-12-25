import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/word_in_sentence.dart';
import '../../core/shuffle/list_source.dart';
import '../../core/shuffle/shuffle_choice.dart';
import '../../core/shuffle/similarity_check.dart';

/// The shuffle snackbar's text (design tonal-queue.js shuffleMsg): "Shuffling 6 songs from
/// playlist “Late night”", "Shuffling by similarity · all 646 songs in your library", or
/// "Shuffle off · back to the list order".
///
/// [name] is the list's name ("Playing from"), [count] how many of its songs the shuffle covers
/// (for similarity only the analysed ones), [libraryCount] every library song, for
/// [isWholeLibrary].
String shuffleMessage(
  AppLocalizations l10n, {
  required ShuffleKind kind,
  required ListSource source,
  required String name,
  required int count,
  required bool isWholeLibrary,
  required int libraryCount,
}) {
  if (kind == ShuffleKind.off) return l10n.shuffleOffSnack;
  final isPartOfLibrary = source == ListSource.library && count < libraryCount;
  final what = isWholeLibrary || (source == ListSource.library && !isPartOfLibrary)
      ? l10n.shuffleSnackWholeLibrary(libraryCount)
      : switch (source) {
          ListSource.playlist => l10n.shuffleSnackFromPlaylist(count, name),
          ListSource.smartPlaylist => l10n.shuffleSnackFromSmartPlaylist(count, name),
          ListSource.mix => l10n.shuffleSnackFromMix(count, name),
          ListSource.album => l10n.shuffleSnackFromAlbum(count, name),
          ListSource.artist => l10n.shuffleSnackByArtist(count, name),
          ListSource.folder => l10n.shuffleSnackFromFolder(count, name),
          ListSource.style => l10n.shuffleSnackFromStyle(count, name),
          ListSource.language => l10n.shuffleSnackFromLanguage(
            count,
            languageWordInSentence(l10n, name),
          ),
          ListSource.favourites => l10n.shuffleSnackFromFavourites(count),
          ListSource.search => l10n.shuffleSnackFromSearch(count),
          ListSource.recentlyPlayed => l10n.shuffleSnackFromRecent(count),
          ListSource.mostPlayed => l10n.shuffleSnackFromMostPlayed(count),
          ListSource.mood => l10n.shuffleSnackFromMood(count, name),
          ListSource.instrument => l10n.shuffleSnackFromInstrument(
            count,
            wordInSentence(l10n, name),
          ),
          ListSource.progression => l10n.shuffleSnackFromProgression(count, name),
          // Library › Songs with a filter on.
          ListSource.library => l10n.shuffleSnackFromLibrary(count),
          ListSource.mapWalk => l10n.shuffleSnackFromMapWalk(count),
          // "6 songs from “Music map · J-pop”".
          ListSource.mapKind || ListSource.other => l10n.shuffleSnackFromOther(count, name),
        };
  return kind == ShuffleKind.similarity
      ? l10n.shuffleSnackSimilarity(what)
      : l10n.shuffleSnackRandom(what);
}

/// The message after a tap of Now playing's shuffle button (design tonal-shufbtn.js), which
/// goes Off → Shuffle → Shuffle by similarity → Off:
/// - to Shuffle: [listMessage] ("Shuffling all 646 songs in your library"), plus "· Tap again
///   for Shuffle by similarity" when [check] says that comes next;
/// - to Shuffle by similarity: what it does, plus "18 of 22 are analysed; the rest play after
///   them." when only some of the songs are;
/// - to Off: [listMessage] ("Shuffle off · back to the list order").
String shuffleTapMessage(
  AppLocalizations l10n, {
  required ShuffleKind kind,
  required String listMessage,
  required SimilarityCheck? check,
}) => switch (kind) {
  ShuffleKind.off => listMessage,
  ShuffleKind.random =>
    check != null && check.isAvailable ? l10n.shuffleSnackTapAgain(listMessage) : listMessage,
  ShuffleKind.similarity =>
    check != null && check.isPartial
        ? l10n.shuffleSnackSimilarityExplainedPartial(check.analysedCount, check.songCount)
        : l10n.shuffleSnackSimilarityExplained,
};
