import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/rescue/song_rescue_sheets.dart';
import 'package:music_player/core/clock.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';
import 'package:music_player/data/backup/backup_document.dart';
import 'package:music_player/features/settings/backup/restore_sheets.dart';
import 'package:music_player/platform/song_rescue_service.dart';

import 'layout/layout_test_kit.dart';

/// Sheets that can't be closed while they work, when the work ends under another page: a tap on the
/// player's notification opens Now playing above them.
void main() {
  Future<Future<Object?>> open(WidgetTester tester, Widget sheet) async {
    await pumpLayoutApp(tester);
    late final Future<Object?> closed;
    await openLayout(tester, (context) {
      closed = showAppBottomSheet<Object?>(context: context, builder: (_) => sheet);
    });
    return closed;
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> openPageAbove(WidgetTester tester, Type sheet) async {
    final navigator = Navigator.of(tester.element(find.byType(sheet)), rootNavigator: true);
    unawaited(
      navigator.push(
        MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('The player'))),
      ),
    );
    await settle(tester);
    expect(find.text('The player'), findsOneWidget);
  }

  testWidgets('Restore this backup?', (tester) async {
    final restoring = Completer<void>();
    await open(
      tester,
      RestoreConfirmSheet(
        document: BackupDocument(createdAt: DateTime(2026, 12), songs: const []),
        fileName: 'backup.zip',
        madeAt: DateTime(2026, 12),
        clock: FixedClock(DateTime(2026, 12, 6)),
        onRestore: () => restoring.future,
      ),
    );
    await tester.tap(find.text('Restore'));
    await tester.pump();
    await openPageAbove(tester, RestoreConfirmSheet);
    restoring.complete();
    await settle(tester);
    expect(find.byType(RestoreConfirmSheet, skipOffstage: false), findsNothing);
    expect(find.text('The player'), findsOneWidget, reason: 'the page above stays');
  });

  testWidgets('Put the song back: its result still arrives', (tester) async {
    final putting = Completer<SongPutBackResult>();
    final closed = await open(
      tester,
      SongRescueSheet(title: 'Long drive', onPutBack: () => putting.future),
    );
    await tester.tap(find.text('Put the song back'));
    await tester.pump();
    await openPageAbove(tester, SongRescueSheet);
    const result = (outcome: SongPutBackOutcome.putBack, rescuedPath: null, otherFilePath: null);
    putting.complete(result);
    await settle(tester);
    expect(find.byType(SongRescueSheet, skipOffstage: false), findsNothing);
    expect(await closed, result);
    expect(find.text('The player'), findsOneWidget, reason: 'the page above stays');
  });

  testWidgets('a failure nobody expected does not lock the sheet', (tester) async {
    await open(
      tester,
      SongRescueSheet(
        title: 'Long drive',
        onPutBack: () async => throw PlatformException(code: 'IOException'),
      ),
    );
    Object? failure;
    await runZonedGuarded(
      () => tester.tap(find.text('Put the song back')),
      (error, _) => failure = error,
    );
    await settle(tester);
    expect(failure, isA<PlatformException>());
    await tester.tap(find.text('Not now'));
    await settle(tester);
    expect(find.byType(SongRescueSheet), findsNothing);
  });
}
