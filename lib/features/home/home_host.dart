import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/shuffle/list_source.dart';

/// What Home needs from other features, filled in by the app: the player (through the player
/// bar's `PlayerController`) and the sound mix pages and their naming.
/// Features never import each other, so this seam stands in.
abstract interface class HomeHost {
  /// [source] is the list's kind, for the shuffle message ("6 songs from Recently played");
  /// [listId] says which mix it is, so "Playing from" can open its page. [source] has no default:
  /// the app's host also serves the mix pages, and Dart uses the implementing method's default.
  Future<void> playSongs(
    List<int> songIds, {
    required String listName,
    int startIndex = 0,
    required ListSource source,
    int? listId,
  });

  /// Plays a song of a row that is not a list of its own (Recently played, Most played), and goes on
  /// through the whole library.
  Future<void> playFromLibrary(int songId);

  /// Short names for a mix from its example song titles (the mixes feature's rule).
  List<String> mixExampleNames(List<String> exampleTitles);

  void openSoundMix(BuildContext context, int mixIndex);
  void openAllSoundMixes(BuildContext context);

  /// "Shuffle all": a plain Shuffle of every song ("Playing from: Whole library").
  Future<void> shuffleWholeLibrary(BuildContext context);
}

/// Fails loudly until the app wires the real host.
class UnwiredHomeHost implements HomeHost {
  const UnwiredHomeHost();

  static Never _unwired() =>
      throw StateError('homeHostProvider is not wired: override it in lib/app.');

  @override
  Future<void> playSongs(
    List<int> songIds, {
    required String listName,
    int startIndex = 0,
    required ListSource source,
    int? listId,
  }) async => _unwired();

  @override
  Future<void> playFromLibrary(int songId) async => _unwired();

  @override
  List<String> mixExampleNames(List<String> exampleTitles) => _unwired();

  @override
  void openSoundMix(BuildContext context, int mixIndex) => _unwired();

  @override
  void openAllSoundMixes(BuildContext context) => _unwired();

  @override
  Future<void> shuffleWholeLibrary(BuildContext context) async => _unwired();
}

final homeHostProvider = Provider<HomeHost>((ref) => const UnwiredHomeHost());
