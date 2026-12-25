import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/trim_song/trim_song_page.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/fake_trim_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/trim_service.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';
import 'tools_layout_kit.dart';

/// "Trim song" holds its words in every language, at normal and at large text.
void main() {
  setUpAll(loadAppFonts);

  const lengthMs = 200000;

  Future<ToolsStage> openPage(
    WidgetTester tester,
    FakeTrimService files, {
    TrimFileInfo info = const TrimFileInfo(
      fileType: 'mp3',
      isSupported: true,
      durationMs: lengthMs,
    ),
  }) async {
    final db = inMemoryDatabase();
    final player = FakePlayerService();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      player.dispose();
      await tester.runAsync(db.close);
    });
    files.files[1] = info;
    final ids = (await tester.runAsync(
      () => seedSongs(db, [scannedSong(1, title: 'Made-up song', durationMs: lengthMs)]),
    ))!;
    final stage = ToolsStage(tester);
    await stage.show(
      [
        databaseProvider.overrideWithValue(db),
        trimServiceProvider.overrideWithValue(files),
        playerServiceProvider.overrideWithValue(player),
      ],
      (context) => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => TrimSongPage(songId: ids.single))),
    );
    return stage;
  }

  testWidgets('the page, the question, trimming and a cut that failed', (tester) async {
    final files = FakeTrimService();
    final stage = await openPage(tester, files);
    await stage.check('Trim song');
    await stage.tap(find.bySemanticsLabel('Move the start 1 second later'));
    await stage.check('Trim song, moved');
    for (final (problem, path) in [
      (TrimProblem.cutFailed, null),
      (TrimProblem.notEnoughSpace, null),
      (TrimProblem.restoreFailed, null),
      (TrimProblem.restoreFailed, 'Music/Rescued songs/one.mp3'),
      (TrimProblem.brokenEarlier, null),
      (TrimProblem.androidTooOld, null),
    ]) {
      final isFirst = problem == TrimProblem.cutFailed;
      files
        ..nextProblem = problem
        ..nextRescuedPath = path
        ..trimGate = isFirst ? Completer<void>() : null;
      await stage.tap(find.text('Save'));
      if (isFirst) await stage.check('Trim question');
      await stage.tap(find.text('Cut and save'));
      if (isFirst) {
        await stage.check('Trim trimming');
        files.trimGate!.complete();
        await stage.settle();
      }
      await stage.check('Trim failed, ${problem.name} ${path == null ? '' : 'path'}');
      await stage.tap(find.text('OK'));
    }
    stage.expectNoFaults();
  });

  for (final (page, info) in [
    ('kind', const TrimFileInfo(fileType: 'wma', isSupported: false, durationMs: lengthMs)),
    ('file', const TrimFileInfo(fileType: 'ogg', isSupported: false, durationMs: lengthMs)),
    (
      'old Android',
      const TrimFileInfo(
        fileType: 'mp3',
        isSupported: false,
        durationMs: lengthMs,
        problem: TrimProblem.androidTooOld,
        androidVersion: '10',
      ),
    ),
  ]) {
    testWidgets('a song that can’t be trimmed: $page', (tester) async {
      final stage = await openPage(tester, FakeTrimService(), info: info);
      await stage.check('Trim refused, $page');
      stage.expectNoFaults();
    });
  }

  testWidgets('reading the song, and a song that can’t be read', (tester) async {
    final files = FakeTrimService()
      ..waveformGate = Completer<void>()
      ..isWaveformBroken = true;
    final stage = await openPage(tester, files);
    await stage.check('Trim reading');
    files.waveformGate!.complete();
    await stage.settle();
    await stage.check('Trim unreadable');
    stage.expectNoFaults();
  });
}
