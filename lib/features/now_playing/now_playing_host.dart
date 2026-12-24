import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/shuffle/shuffle_choice.dart';
import '../../data/database/enums.dart';

/// What Now playing shows about the queue beyond the player: the list it plays from and
/// the shuffle kind. The app fills it from the player bar's `PlaybackSession`.
@immutable
class NowPlayingSession {
  const NowPlayingSession({
    this.listName,
    this.canOpenList = false,
    this.shuffleKind = ShuffleKind.off,
  });

  final String? listName;

  /// The list has a page of its own (a playlist, album, artist, folder, label or mix) and is still
  /// there: a tap on its name opens it ([NowPlayingHost.openPlayingList]).
  final bool canOpenList;
  final ShuffleKind shuffleKind;

  @override
  bool operator ==(Object other) =>
      other is NowPlayingSession &&
      other.listName == listName &&
      other.canOpenList == canOpenList &&
      other.shuffleKind == shuffleKind;

  @override
  int get hashCode => Object.hash(listName, canOpenList, shuffleKind);
}

/// What Now playing needs from other features, filled in by the app (an adapter over the player
/// bar's `PlayerController` and the Queue page). Features never import each other.
abstract interface class NowPlayingHost {
  /// Opens the Shuffle sheet (Off, Shuffle, Shuffle by similarity) and applies the pick
  /// (a long-press of the shuffle button).
  Future<void> chooseShuffle(BuildContext context);

  /// A tap of the shuffle button: goes on to the next kind, Off → Shuffle → Shuffle by
  /// similarity → Off, as the notification's button does.
  Future<void> tapShuffle();

  /// Puts [songIds] right after the current song, in order (More like this › Play these next).
  Future<void> playAllNext(List<int> songIds);

  /// Plays [songId], which is not the song playing now, from [positionMs]. The queue stays when the song
  /// is in it.
  Future<void> playSongFrom(int songId, {required int positionMs});

  void openQueue(BuildContext context);

  /// Closes Now playing ([context]'s page) and shows the page of the list it plays from.
  void openPlayingList(BuildContext context);

  /// Opens the sheet "EQ & FX" (the equalizer page is one tap further).
  void openEffects(BuildContext context);

  /// Opens the equalizer page at Loudness levelling.
  void openLevelling(BuildContext context);

  /// Opens Settings at the group Chords; ends when the user comes back.
  Future<void> openChordSettings(BuildContext context);

  /// Song info › "Wrong?" on a tag row: what the sheet shows to fix [field] of [songId], in place
  /// of Song info. It calls [onClose] to go back to Song info. [sheetContext] is the sheet's own
  /// context: it stays when this view goes, for the snackbar and what follows.
  Widget wrongTagView(
    BuildContext sheetContext,
    int songId,
    LabelField field, {
    required VoidCallback onClose,
  });

  /// The same for "Wrong?" on the Mood and Instruments rows, an instrument chip and "Add an
  /// instrument". [tappedTag] is the tapped chip's name (`violin`), listed first.
  Widget wrongFamilyTagView(
    BuildContext sheetContext,
    int songId,
    TagFamily family, {
    required VoidCallback onClose,
    String? tappedTag,
  });

  /// Song info › "Undo" on a fixed Mood or Instruments row: back to the
  /// AI's tags, with a snackbar Undo.
  void undoFamilyFix(BuildContext context, int songId, TagFamily family);
}

/// Fails loudly until the app wires the real host.
class UnwiredNowPlayingHost implements NowPlayingHost {
  const UnwiredNowPlayingHost();

  static Never _unwired() =>
      throw StateError('nowPlayingHostProvider is not wired: override it in lib/app.');

  @override
  Future<void> chooseShuffle(BuildContext context) async => _unwired();

  @override
  Future<void> tapShuffle() async => _unwired();

  @override
  Future<void> playAllNext(List<int> songIds) async => _unwired();

  @override
  Future<void> playSongFrom(int songId, {required int positionMs}) async => _unwired();

  @override
  void openQueue(BuildContext context) => _unwired();

  @override
  void openPlayingList(BuildContext context) => _unwired();

  @override
  void openEffects(BuildContext context) => _unwired();

  @override
  void openLevelling(BuildContext context) => _unwired();

  @override
  Future<void> openChordSettings(BuildContext context) async => _unwired();

  @override
  Widget wrongTagView(
    BuildContext sheetContext,
    int songId,
    LabelField field, {
    required VoidCallback onClose,
  }) => _unwired();

  @override
  Widget wrongFamilyTagView(
    BuildContext sheetContext,
    int songId,
    TagFamily family, {
    required VoidCallback onClose,
    String? tappedTag,
  }) => _unwired();

  @override
  void undoFamilyFix(BuildContext context, int songId, TagFamily family) => _unwired();
}

final nowPlayingHostProvider = Provider<NowPlayingHost>((ref) => const UnwiredNowPlayingHost());

/// The session; the app overrides it with one that follows the player bar's controller.
final nowPlayingSessionProvider = Provider<NowPlayingSession>((ref) => const NowPlayingSession());
