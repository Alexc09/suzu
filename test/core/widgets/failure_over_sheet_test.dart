import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';
import 'package:music_player/core/widgets/save_or_tell.dart';
import 'package:music_player/core/widgets/sheet_message.dart';

import '../ui_test_kit.dart';

/// A failed Undo or save is told once over a sheet, and on the page when the sheet has closed by then.
void main() {
  setUpAll(loadAppFonts);
  final nav = GlobalKey<NavigatorState>();
  late Completer<void> write;
  late int undoCalls;

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> openWithMessage(WidgetTester t, {bool still = true}) async {
    usePhoneWindow(t);
    write = Completer<void>();
    undoCalls = 0;
    await t.pumpWidget(
      themedApp(
        const Center(child: Text('page')),
        navigatorKey: nav,
        disableAnimations: still,
      ),
    );
    final page = t.element(find.text('page'));
    final messenger = ScaffoldMessenger.of(page);
    final message = SheetMessage();
    // As showSongInfoSheet, showExportSheet, showChordProgressionSheet and showEffectsSheet do.
    unawaited(() async {
      await showModalBottomSheet<void>(
        context: page,
        builder: (_) => SheetMessageScope(
          message: message,
          child: const SizedBox(height: 300, child: Center(child: Text('sheet'))),
        ),
      );
      message.moveToPage(messenger);
    }());
    await settle(t);
    showSnackBarOverSheet(
      t.element(find.text('sheet')),
      message: 'Changed',
      onUndo: () {
        undoCalls++;
        return undoCalls == 1 ? write.future : null;
      },
    );
    await settle(t);
    await t.tap(find.text('Undo'));
    await t.pump();
  }

  const full = FileSystemException('full');

  for (final still in [true, false]) {
    testWidgets('the sheet stays open: Try again works (still: $still)', (t) async {
      await openWithMessage(t, still: still);
      write.completeError(full);
      await settle(t);
      expect(find.text('Couldn’t undo.'), findsOneWidget);
      await t.tap(find.text('Try again'));
      await settle(t);
      expect(undoCalls, 2);
      expect(find.text('Couldn’t undo.'), findsNothing);
      nav.currentState!.pop();
      await settle(t);
      expect(find.byType(ScaffoldMessenger), findsOneWidget, reason: 'overlay left behind');
      await t.pump(const Duration(seconds: 6));
    });

    testWidgets('the sheet closes, then the write fails (still: $still)', (t) async {
      await openWithMessage(t, still: still);
      nav.currentState!.pop();
      await settle(t);
      expect(find.text('sheet'), findsNothing);
      write.completeError(full);
      await settle(t);
      expect(find.text('Couldn’t undo.'), findsOneWidget);
      await t.pump(const Duration(seconds: 6));
    });

    testWidgets('"Couldn’t undo." shows, then the sheet closes (still: $still)', (t) async {
      await openWithMessage(t, still: still);
      write.completeError(full);
      await settle(t);
      expect(find.text('Couldn’t undo.'), findsOneWidget);
      nav.currentState!.pop();
      await settle(t);
      expect(find.text('Couldn’t undo.'), findsOneWidget);
      await t.pump(const Duration(seconds: 6));
    });
  }

  testWidgets('a save from inside the sheet fails after the sheet closed', (t) async {
    await openWithMessage(t);
    write.complete();
    await settle(t);
    final save = Completer<bool>();
    unawaited(saveOrTell(t.element(find.text('sheet')), () => save.future));
    nav.currentState!.pop();
    await settle(t);
    save.completeError(full);
    await settle(t);
    expect(find.text('Couldn’t save. Nothing was changed.'), findsOneWidget);
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('another sheet opens over it while the Undo is written, which fails', (t) async {
    await openWithMessage(t);
    unawaited(
      showAppBottomSheet<void>(
        context: t.element(find.text('sheet')),
        builder: (_) => const SizedBox(height: 200, child: Text('second')),
      ),
    );
    await settle(t);
    expect(find.text('second'), findsOneWidget);
    write.completeError(full);
    await settle(t);
    expect(t.takeException(), isNull);
    expect(find.text('Couldn’t undo.'), findsOneWidget);
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('Try again on the page after the sheet closed, failing twice', (t) async {
    await openWithMessage(t);
    write.completeError(full);
    await settle(t);
    nav.currentState!.pop();
    await settle(t);
    await t.tap(find.text('Try again'));
    await settle(t);
    expect(undoCalls, 2);
    expect(find.text('Couldn’t undo.'), findsNothing);
    expect(find.byType(ScaffoldMessenger), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
