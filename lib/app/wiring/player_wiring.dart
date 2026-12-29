import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../../data/database/enums.dart';
import '../../data/providers.dart';
import '../../data/playback/speed_pitch_controller.dart';
import '../../features/export/export_choice_sheet.dart';
import '../../features/export/export_sources.dart';
import '../../features/home/home_host.dart';
import '../../features/mixes/all_sound_mixes_page.dart';
import '../../features/mixes/mix_names.dart' as mixes;
import '../../features/mixes/mixes_host.dart';
import '../../features/mixes/sound_mix_page.dart';
import '../../features/now_playing/now_playing_host.dart';
import '../../features/player_bar/player_bar.dart';
import '../../features/queue/queue_host.dart';
import '../../features/queue/queue_page.dart';
import '../../features/settings/settings_page.dart';
import '../../features/sound/effects/effects_sheet.dart';
import '../../features/sound/sound_page.dart';
import '../../features/tag_fixes/family_fix_flow.dart' as tag_fixes;
import '../../features/tag_fixes/tag_fix_flow.dart' as tag_fixes;
import '../../platform/providers.dart';
import 'app_navigation.dart';
import 'playing_playlist.dart';
import 'shuffle_wiring.dart';
import '../../core/shuffle/list_source.dart';

void _push(BuildContext context, WidgetBuilder builder) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: builder));

/// What "Playing from" says when a song or a shuffle plays from all songs.
String wholeLibraryNameOf(Ref ref) =>
    appL10nOf(ref.read(rootNavigatorKeyProvider)).shuffleScopeWholeLibrary;

/// Home, Sound mixes, Now playing and Queue, over the player bar's [PlayerController].
class PlayerHosts implements HomeHost, MixesHost, NowPlayingHost, QueueHost {
  PlayerHosts(this._ref);

  final Ref _ref;

  PlayerController get _controller => _ref.read(playerControllerProvider.notifier);

  @override
  Future<void> playSongs(
    List<int> songIds, {
    required String listName,
    int startIndex = 0,
    required ListSource source,
    int? listId,
  }) => _controller.playSongs(
    songIds,
    listName: listName,
    startIndex: startIndex,
    source: source,
    listId: listId,
  );

  @override
  Future<void> playFromLibrary(int songId) =>
      _controller.playFromLibrary(songId, listName: wholeLibraryNameOf(_ref));

  @override
  Future<void> shuffleSongs(
    BuildContext context,
    List<int> songIds, {
    required String listName,
    bool withOptions = false,
    required ListSource source,
    int? listId,
  }) => _ref
      .read(shuffleFlowProvider)
      .shuffleList(
        context,
        songIds,
        listName: listName,
        withOptions: withOptions,
        source: source,
        listId: listId,
      );

  @override
  void exportMix(BuildContext context, {required String title, required List<int> songIds}) =>
      showExportSheet(context, ExportSoundMix(title: title, songIds: songIds));

  @override
  List<String> mixExampleNames(List<String> exampleTitles) => mixes.mixExampleNames(exampleTitles);

  @override
  void openSoundMix(BuildContext context, int mixIndex) =>
      Navigator.of(context).push(soundMixRoute(mixIndex));

  @override
  void openAllSoundMixes(BuildContext context) => _push(context, (_) => const AllSoundMixesPage());

  @override
  Future<Future<void> Function()> playNext(int songId) => _controller.playNext(songId);

  @override
  Future<Future<void> Function()> addToEnd(int songId) async =>
      (await _controller.addToEnd(songId)).$2;

  @override
  bool isSongPlayingError(Object error) => error is SongIsPlayingException;

  @override
  Future<void> chooseShuffle(BuildContext context) =>
      _ref.read(shuffleFlowProvider).changeShuffle(context);

  @override
  Future<void> tapShuffle() => _ref.read(shuffleFlowProvider).tapShuffle();

  @override
  Future<void> shuffleWholeLibrary(BuildContext context) =>
      _ref.read(shuffleFlowProvider).shuffleWholeLibrary(context);

  @override
  Future<void> playAllNext(List<int> songIds) => _controller.playAllNext(songIds);

  @override
  Future<void> playSongFrom(int songId, {required int positionMs}) =>
      _controller.playSongFrom(songId, positionMs: positionMs, listName: wholeLibraryNameOf(_ref));

  @override
  void openQueue(BuildContext context) => Navigator.of(context).push(QueuePage.route());

  @override
  void openPlayingList(BuildContext context) => openPlayingListPage(_ref, context);

  @override
  void openEffects(BuildContext context) => showEffectsSheet(context);

  @override
  void openLevelling(BuildContext context) =>
      Navigator.of(context).push(SoundPage.route(showLevelling: true));

  @override
  Future<void> openChordSettings(BuildContext context) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const SettingsPage(startsAtChords: true)));

  @override
  Widget wrongTagView(
    BuildContext sheetContext,
    int songId,
    LabelField field, {
    required VoidCallback onClose,
  }) => tag_fixes.wrongTagView(sheetContext, songId: songId, field: field, onClose: onClose);

  @override
  Widget wrongFamilyTagView(
    BuildContext sheetContext,
    int songId,
    TagFamily family, {
    required VoidCallback onClose,
    String? tappedTag,
  }) => tag_fixes.wrongFamilyTagView(
    sheetContext,
    songId: songId,
    family: family,
    onClose: onClose,
    tappedTag: tappedTag,
  );

  @override
  void undoFamilyFix(BuildContext context, int songId, TagFamily family) =>
      tag_fixes.backToFamilyAiGuess(context, songId: songId, family: family);

  @override
  Future<void> moveSong(
    QueuedSong song, {
    required List<QueuedSong> above,
    required List<QueuedSong> below,
  }) => _controller.moveSong(song, above: above, below: below);

  @override
  Future<Future<void> Function()> removeAt(int queueIndex) => _controller.removeAt(queueIndex);

  @override
  Future<(int count, Future<void> Function() undo)> clearAddedByYou() =>
      _controller.clearAddedByYou();
}

final playerHostsProvider = Provider<PlayerHosts>(PlayerHosts.new);

/// Fills the player seams of Home, Sound mixes, Now playing and Queue.
List<Override> playerOverrides() => [
  homeHostProvider.overrideWith((ref) => ref.watch(playerHostsProvider)),
  mixesHostProvider.overrideWith((ref) => ref.watch(playerHostsProvider)),
  nowPlayingHostProvider.overrideWith((ref) => ref.watch(playerHostsProvider)),
  queueHostProvider.overrideWith((ref) => ref.watch(playerHostsProvider)),
  nowPlayingSessionProvider.overrideWith((ref) {
    final session = ref.watch(playerControllerProvider);
    return NowPlayingSession(
      listName: session.listName,
      canOpenList: ref.watch(playingListPageProvider) != null,
      shuffleKind: session.shuffleKind,
    );
  }),
  queueSessionProvider.overrideWith((ref) {
    final session = ref.watch(playerControllerProvider);
    return QueueSession(
      listName: session.listName,
      shuffleKind: session.shuffleKind,
      playNextCopies: session.playNextCopies,
      addedToEndCopies: session.addedToEndCopies,
    );
  }),
  // Speed and pitch (milestone 2): one bridge call per change.
  sendSpeedPitchProvider.overrideWith(
    (ref) =>
        (value) => ref.read(playerServiceProvider).setSpeedAndPitch(value.speed, value.pitchHeard),
  ),
];

/// Plays next or adds to the end in one queue change, in the order given, and says so in a
/// snackbar with Undo (spec §6.10). The song playing now is skipped; if it was the only one,
/// "This song is playing now" shows instead. Play next of one song names it, as Queue ⋮ does
/// (user, 2026-12-06; review R3-B02). Used by the screens whose seams carry no context
/// (Library, Styles, Playlists, Search) and selection mode.
Future<void> queueSongsWithSnackBar(Ref ref, List<int> songIds, {required bool isPlayNext}) async {
  final key = ref.read(rootNavigatorKeyProvider);
  final controller = ref.read(playerControllerProvider.notifier);
  // The song playing now and songs that are gone are skipped, so the message counts only the others.
  final currentSongId = (await ref.read(playerServiceProvider).getState()).currentSongId;
  final playable = await playableSongs(ref.read(libraryRepositoryProvider), songIds.toSet());
  final queuedIds = {
    for (final song in playable)
      if (song.id != currentSongId) song.id,
  };
  final undo = isPlayNext
      ? await controller.playAllNext(songIds)
      : await controller.addAllToEnd(songIds);
  if (undo == null) {
    // Every song is gone from the phone: nothing plays now, and nothing changed.
    if (!songIds.contains(currentSongId)) return;
    showRootSnackBar(key, message: appL10nOf(key).mixesSongIsPlaying);
    return;
  }
  final l10n = appL10nOf(key);
  final String message;
  if (!isPlayNext) {
    message = l10n.mixesAddedToEnd;
  } else if (queuedIds.length == 1) {
    final songs = await ref.read(libraryRepositoryProvider).songsByIds(queuedIds);
    message = songs.isEmpty ? l10n.queuePlaysNextCount(1) : l10n.queuePlaysNext(songs.single.title);
  } else {
    message = l10n.queuePlaysNextCount(queuedIds.length);
  }
  showRootSnackBar(key, message: message, onUndo: undo);
}
