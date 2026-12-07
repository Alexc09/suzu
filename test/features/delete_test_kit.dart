import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/app_menu.dart';
import 'package:music_player/core/delete/delete_songs_seam.dart';
import 'package:music_player/core/delete/in_list_undo.dart';
import 'package:music_player/core/selection/selectable_song_list.dart';

/// Shared setup for the "Delete from phone" tests of the feature screens.

/// Notes each call of the delete seam as `ids place:<listKey> <songIds>` (or `place:none`).
class DeleteRecorder {
  final List<String> calls = [];

  Override get override => deleteSongsProvider.overrideWithValue(
    (context, songIds, {SongListPlace? place}) async => calls.add(describe(songIds, place)),
  );

  /// How [calls] writes one call, for the expected values.
  static String describe(List<int> songIds, SongListPlace? place) =>
      place == null ? '$songIds place:none' : '$songIds place:${place.listKey} ${place.songIds}';
}

/// The open popup menu's item labels, top to bottom.
List<String> openMenuLabels() => [
  for (final item in find.byWidgetPredicate((widget) => widget is AppMenuChoice).evaluate())
    [
      for (final text
          in find
              .descendant(
                of: find.byElementPredicate((e) => e == item),
                matching: find.byType(Text),
              )
              .evaluate())
        (text.widget as Text).data ?? '',
    ].join(' '),
];

/// An In-list Undo for [songId], deleted from [listKey] when it showed [songIdsBefore].
InListUndo inListUndoFor(Object listKey, List<int> songIdsBefore, int songId) => InListUndo(
  listKey: listKey,
  songIdsBefore: songIdsBefore,
  songId: songId,
  title: 'Deleted Song',
  onUndo: () {},
);

/// Shows [undo] as the In-list Undo strip.
Override showInListUndo(InListUndo undo) =>
    inListUndoProvider.overrideWith(() => _FixedInListUndo(undo));

class _FixedInListUndo extends InListUndoNotifier {
  _FixedInListUndo(this._undo);

  final InListUndo _undo;

  @override
  InListUndo? build() => _undo;
}

/// The texts [titles] (song titles, group headers) and the In-list Undo strip on screen, top to
/// bottom; the strip shows as "strip".
List<String> itemsInOrder(List<String> titles) {
  final found = <(double, String)>[
    for (final title in titles)
      for (final element in find.text(title).evaluate()) (_topOf(element), title),
    for (final element in find.byType(InListUndoStrip).evaluate()) (_topOf(element), 'strip'),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
  return [for (final (_, name) in found) name];
}

double _topOf(Element element) =>
    (element.renderObject! as RenderBox).localToGlobal(Offset.zero).dy;
