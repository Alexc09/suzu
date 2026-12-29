import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/data/library_chords/library_chords_controller.dart';
import 'package:music_player/platform/library_chords_service.dart';
import 'package:music_player/data/chords/library_progressions.dart';
import 'package:music_player/data/chords/library_progressions_repository.dart';
import 'package:music_player/data/chords/own_progression.dart';
import 'package:music_player/data/chords/own_progressions_repository.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/platform/models.dart' show ChordModel;
import 'package:music_player/shared/progressions/open_progressions.dart';

import '../../core/ui_test_kit.dart';
import '../../data/chords/library_progressions_kit.dart';

/// The user's own progressions in memory: the pages only need what they show and save.
class FakeOwnProgressions implements OwnProgressionsRepository {
  FakeOwnProgressions([this.all = const []]);

  List<OwnProgression> all;
  bool fails = false;

  /// Undo of a change finds that this one has the old name or loop by now.
  OwnProgression? clashAtUndo;

  /// Changes wait for this.
  Completer<void>? pause;
  int _added = 0;

  void Function()? onChange;

  void _set(List<OwnProgression> changed) {
    if (fails) throw StateError('disk full');
    all = [...changed]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    onChange?.call();
  }

  @override
  Stream<List<OwnProgression>> watchAll() => Stream.value(all);

  @override
  Future<OwnProgression> add(String name, List<OwnStep> steps) async {
    final added = OwnProgression(
      id: 'own-new${_added++}',
      name: name.trim(),
      steps: steps,
      createdAt: DateTime(2026, 6, 1 + _added),
    );
    _set([...all, added]);
    return added;
  }

  @override
  Future<UndoOwnChange?> change(OwnProgression old, String name, List<OwnStep> steps) async {
    await pause?.future;
    final changed = OwnProgression(
      id: old.id,
      name: name.trim(),
      steps: steps,
      createdAt: old.createdAt,
    );
    _replace(old, changed);
    if (changed == old) return null;
    return () async {
      if (clashAtUndo == null && all.contains(changed)) _replace(changed, old);
      return clashAtUndo;
    };
  }

  void _replace(OwnProgression old, OwnProgression changed) =>
      _set([for (final own in all) own.id == old.id ? changed : own]);

  @override
  Future<void> delete(OwnProgression progression) async {
    await pause?.future;
    _set([
      for (final own in all)
        if (own.id != progression.id) own,
    ]);
  }

  @override
  Future<void> putBack(OwnProgression progression) async => _set([...all, progression]);
}

/// A count that the test answers when it wants to.
typedef AskedCount = ({
  List<OwnStep> steps,
  String? replacesId,
  bool Function() isCancelled,
  void Function(int? count) answer,
  void Function() fail,
});

OwnProgression ownOf(String name, List<OwnStep> steps, {String? id, int day = 1}) => OwnProgression(
  id: id ?? 'own-$day',
  name: name,
  steps: steps,
  createdAt: DateTime(2026, 1, day),
);

/// The library has 42 songs with chords; [songs] says which progressions they have.
LibraryProgressions libraryOf(Map<String, int> songs, {int waiting = 0}) {
  final names = <int, Set<String>>{for (var id = 0; id < 42; id++) id: {}};
  for (final MapEntry(key: name, value: count) in songs.entries) {
    for (var id = 0; id < count; id++) {
      names[id]!.add(name);
    }
  }
  return LibraryProgressions(
    namesBySongId: names,
    waitingSongIds: {for (var id = 100; id < 100 + waiting; id++) id},
  );
}

/// [library] as it is loaded with the user's [own] progressions.
LibraryProgressions _withOwn(LibraryProgressions library, List<OwnProgression> own) =>
    LibraryProgressions(
      namesBySongId: library.namesBySongId,
      waitingSongIds: library.waitingSongIds,
      ownIds: {for (final progression in own) progression.id},
    );

const sampleSongCounts = {
  'own-1': 8,
  'axis': 17,
  'fifties': 1,
  'royalRoad': 5,
  'turnaround': 3,
  'mixolydian': 2,
  'andalusian': 4,
  'loop-1-4-6m-5': 7,
  'loop-1-3-6m-4': 2,
};

void _openNothing(BuildContext context, String id) {}

Widget progressionsApp(
  Widget page, {
  Key? key,
  required FakeOwnProgressions own,
  LibraryProgressions? library,
  Stream<LibraryProgressions>? libraries,
  LibraryProgressionsRepository? counter,
  bool hasFailed = false,
  void Function(BuildContext context, String id)? openSongs = _openNothing,
  void Function(BuildContext context, WidgetRef ref)? openAllChords,
  LibraryChordsStatus chordsRun = LibraryChordsStatus.none,
  bool isAiOn = true,
  Brightness brightness = Brightness.light,
  double textScale = 1,
  TextDirection? textDirection,
  Locale? locale,
}) => ProviderScope(
  key: key,
  overrides: [
    knownProgressionsProvider.overrideWithValue(realKnownProgressions),
    ownProgressionsRepositoryProvider.overrideWithValue(own),
    ownProgressionsProvider.overrideWith((ref) {
      own.onChange = ref.invalidateSelf;
      return Stream.value(own.all);
    }),
    libraryProgressionsProvider.overrideWith(
      (ref) => libraries ?? Stream.value(_withOwn(library ?? libraryOf(sampleSongCounts), own.all)),
    ),
    hasProgressionsFailedProvider.overrideWithValue(hasFailed),
    openProgressionSongsProvider.overrideWithValue(openSongs),
    openAllChordsSheetProvider.overrideWithValue(openAllChords),
    libraryChordsProvider.overrideWithBuild((ref, _) => chordsRun),
    aiEnabledProvider.overrideWithValue(isAiOn),
    if (counter != null) libraryProgressionsRepositoryProvider.overrideWithValue(counter),
  ],
  child: themedApp(
    page,
    brightness: brightness,
    textScale: textScale,
    textDirection: textDirection,
    locale: locale,
    disableAnimations: true,
  ),
);

/// Counts songs only when the test answers.
class FakeSongCounter implements LibraryProgressionsRepository {
  final List<AskedCount> asked = [];

  @override
  Future<int?> countSongsWith(
    List<OwnStep> steps,
    ChordModel setting, {
    String? replacesId,
    bool Function()? isCancelled,
  }) {
    final result = Completer<int?>();
    asked.add((
      steps: steps,
      replacesId: replacesId,
      isCancelled: isCancelled!,
      answer: result.complete,
      fail: () => result.completeError(StateError('no chords')),
    ));
    return result.future;
  }

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Saves what is on screen in the folder PROGRESSION_PICTURES, to look at.
Future<void> savePicture(WidgetTester tester, String name) async {
  final folder = Platform.environment['PROGRESSION_PICTURES'];
  if (folder == null) return;
  final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  await tester.runAsync(() async {
    final image = await layer.toImage(Offset.zero & tester.view.physicalSize);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$folder/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}
