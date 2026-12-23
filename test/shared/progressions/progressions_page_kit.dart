import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_typography.dart';
import 'package:music_player/data/chords/library_progressions.dart';
import 'package:music_player/data/chords/library_progressions_repository.dart';
import 'package:music_player/data/chords/own_progression.dart';
import 'package:music_player/data/chords/own_progressions_repository.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/platform/models.dart' show ChordModel;

import '../../core/ui_test_kit.dart';
import '../../data/chords/library_progressions_kit.dart';

/// The user's own progressions in memory: the pages only need what they show and save.
class FakeOwnProgressions implements OwnProgressionsRepository {
  FakeOwnProgressions([this.all = const []]);

  List<OwnProgression> all;
  bool fails = false;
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
  Future<void> change(OwnProgression old, String name, List<OwnStep> steps) async => _set([
    for (final own in all)
      if (own.id == old.id)
        OwnProgression(id: old.id, name: name.trim(), steps: steps, createdAt: old.createdAt)
      else
        own,
  ]);

  @override
  Future<void> delete(OwnProgression progression) async => _set([
    for (final own in all)
      if (own.id != progression.id) own,
  ]);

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

/// The chord signs in button words come from a font of the phone; for the pictures, one of the Mac.
Future<void> loadSignFont() async {
  if (Platform.environment['PROGRESSION_PICTURES'] == null) return;
  final font = File('/System/Library/Fonts/Apple Symbols.ttf').readAsBytesSync();
  await (FontLoader(
    AppFonts.cjkFallback.first,
  )..addFont(Future.value(ByteData.sublistView(font)))).load();
}

Widget progressionsApp(
  Widget page, {
  required FakeOwnProgressions own,
  LibraryProgressions? library,
  LibraryProgressionsRepository? counter,
  bool hasFailed = false,
  Brightness brightness = Brightness.light,
  double textScale = 1,
  TextDirection? textDirection,
}) => ProviderScope(
  overrides: [
    knownProgressionsProvider.overrideWithValue(realKnownProgressions),
    ownProgressionsRepositoryProvider.overrideWithValue(own),
    ownProgressionsProvider.overrideWith((ref) {
      own.onChange = ref.invalidateSelf;
      return Stream.value(own.all);
    }),
    libraryProgressionsProvider.overrideWith(
      (ref) => Stream.value(library ?? libraryOf(sampleSongCounts)),
    ),
    hasProgressionsFailedProvider.overrideWithValue(hasFailed),
    if (counter != null) libraryProgressionsRepositoryProvider.overrideWithValue(counter),
  ],
  child: themedApp(
    page,
    brightness: brightness,
    textScale: textScale,
    textDirection: textDirection,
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
