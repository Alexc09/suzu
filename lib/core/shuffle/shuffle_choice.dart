import 'package:flutter/widgets.dart';

/// How the songs after the current one are ordered (user decision, 2026-12-04).
enum ShuffleKind {
  /// The list's own order.
  off,

  /// Plain random order. Songs by one artist are not kept apart.
  random,

  /// Each next song is similar to the one before (needs AI tags).
  similarity,
}

/// Which songs a shuffle uses.
enum ShuffleScope {
  /// The list the shuffle was started from (a playlist, album, style…).
  thisList,

  /// Every song in the library.
  wholeLibrary,
}

/// What the user picked in the Shuffle sheet.
@immutable
class ShuffleChoice {
  const ShuffleChoice(this.kind, this.scope);

  final ShuffleKind kind;
  final ShuffleScope scope;

  @override
  bool operator ==(Object other) =>
      other is ShuffleChoice && other.kind == kind && other.scope == scope;

  @override
  int get hashCode => Object.hash(kind, scope);

  @override
  String toString() => 'ShuffleChoice($kind, $scope)';
}

/// A page's Shuffle button: opens the Shuffle sheet for [songIds] (in list order) and plays the
/// pick. [isWholeLibrary] says the list already is the whole library, so there is no scope to
/// choose. Filled in by the app; features never import each other.
typedef ShuffleSongsCallback =
    Future<void> Function(
      BuildContext context,
      List<int> songIds, {
      bool isWholeLibrary,
    });
