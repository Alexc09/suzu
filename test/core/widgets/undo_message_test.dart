import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/delete/delete_undo_card.dart';
import 'package:music_player/core/delete/undo_countdown_look.dart';
import 'package:music_player/core/theme/app_motion.dart';
import 'package:music_player/core/widgets/sheet_message.dart';
import 'package:music_player/core/widgets/undo_snackbar.dart';

import '../ui_test_kit.dart';

/// Messages with Undo look and behave as the Undo card after a delete, on a page and over a sheet.
void main() {
  setUpAll(loadAppFonts);

  const removed = 'Removed “Paper Lanterns”';
  const seconds = AppMotion.deleteUndoCard;
  final navigatorKey = GlobalKey<NavigatorState>();
  late int undoCount;
  setUp(() => undoCount = 0);

  Future<BuildContext> showPage(
    WidgetTester tester, {
    double textScale = 1,
    bool disableAnimations = false,
    Size size = phoneSize,
  }) async {
    usePhoneWindow(tester, size: size);
    await tester.pumpWidget(
      themedApp(
        const Center(child: Text('page')),
        textScale: textScale,
        disableAnimations: disableAnimations,
        navigatorKey: navigatorKey,
      ),
    );
    return tester.element(find.text('page'));
  }

  Future<BuildContext> showRemoved(
    WidgetTester tester, {
    String message = removed,
    double textScale = 1,
    bool disableAnimations = false,
    Size size = phoneSize,
  }) async {
    final page = await showPage(
      tester,
      textScale: textScale,
      disableAnimations: disableAnimations,
      size: size,
    );
    showAppSnackBar(page, message: message, onUndo: () => undoCount++);
    await tester.pump();
    return page;
  }

  final fill = find.byWidgetPredicate(
    (widget) => widget is CustomPaint && widget.painter is UndoFillPainter,
  );

  /// The share of the time used, as the fill on screen has it.
  double used(WidgetTester tester) =>
      (tester.widget<CustomPaint>(fill).painter! as UndoFillPainter).elapsed.value;

  testWidgets('it fills up in 5 s, then goes', (tester) async {
    await showRemoved(tester);
    expect(used(tester), 0);
    await tester.pump(seconds * 0.5);
    expect(used(tester), closeTo(0.5, 0.01));
    await tester.pump(seconds * 0.48);
    expect(find.text(removed), findsOneWidget);
    await tester.pump(seconds * 0.03);
    await pumpMessage(tester);
    expect(find.text(removed), findsNothing);
    expect(undoCount, 0);
  });

  testWidgets('its Undo is the pill of the delete card, and works once', (tester) async {
    await showRemoved(tester);
    await tester.pump(seconds * 0.2);
    await tester.tap(find.byType(UndoPill));
    await tester.pump();
    await tester.tap(find.byType(UndoPill), warnIfMissed: false);
    await pumpMessage(tester);
    expect(undoCount, 1);
    expect(find.text(removed), findsNothing);
  });

  testWidgets('it waits while touched', (tester) async {
    await showRemoved(tester);
    await tester.pump(seconds * 0.4);
    final finger = await tester.startGesture(tester.getCenter(find.text(removed)));
    await tester.pump(seconds * 2);
    expect(used(tester), closeTo(0.4, 0.01));
    await finger.up();
    await tester.pump();
    await tester.pump(seconds * 0.2);
    expect(used(tester), closeTo(0.6, 0.01));
  });

  testWidgets('a sideways swipe sends it away', (tester) async {
    await showRemoved(tester);
    await tester.pump(const Duration(seconds: 1));
    await tester.fling(find.text(removed), const Offset(300, 0), 1000);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text(removed), findsNothing);
    expect(undoCount, 0);
  });

  testWidgets('the message that Undo shows stays', (tester) async {
    final page = await showPage(tester);
    showAppSnackBar(
      page,
      message: removed,
      onUndo: () => showAppSnackBar(page, message: 'Restored'),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byType(UndoPill));
    await pumpMessage(tester);
    expect(find.text('Restored'), findsOneWidget);
  });

  testWidgets('with animations off it still stays 5 s, and fills in steps', (tester) async {
    // What Android's "Remove animations" sets: Flutter then shortens its animations.
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await showRemoved(tester, disableAnimations: true);
    await tester.pump(seconds * 0.5);
    expect(used(tester), closeTo(0.5, 0.01));
    expect((tester.widget<CustomPaint>(fill).painter! as UndoFillPainter).isStepped, isTrue);
    await tester.pump(seconds * 0.51);
    await pumpMessage(tester);
    expect(find.text(removed), findsNothing);
  });

  testWidgets('with a screen reader on it stays and does not fill', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      accessibleNavigation: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await showRemoved(tester);
    await tester.pump(seconds * 3);
    expect(find.text(removed), findsOneWidget);
    expect(used(tester), 0);
  });

  testWidgets('at 200% text on a narrow phone the pill goes below the words, inside the card', (
    tester,
  ) async {
    await showRemoved(tester, textScale: largeTextScale, size: const Size(300, 640));
    await tester.pump(const Duration(seconds: 1));
    final card = tester.getRect(fill);
    final words = tester.getRect(find.text(removed));
    final pill = tester.getRect(find.byType(UndoPill));
    expect(pill.top, greaterThanOrEqualTo(words.bottom));
    expect(card.contains(words.topLeft) && card.contains(pill.bottomRight), isTrue);
    expectTextWhole(tester, find.text('Undo'), within: find.byType(UndoPill));
  });

  testWidgets('a long message takes more lines, with the fill behind all of them', (tester) async {
    const long =
        'Removed 24 songs from “Rainy evenings in the kitchen, slow and quiet, for two people”';
    await showRemoved(tester, message: long);
    await tester.pump(const Duration(seconds: 1));
    final words = tester.getRect(find.text(long));
    expect(words.height, greaterThan(tester.getSize(find.text('Undo')).height * 1.5));
    expect(tester.getSize(fill).height, greaterThanOrEqualTo(words.height));
    expect(tester.renderObject<RenderParagraph>(find.text(long)).didExceedMaxLines, isFalse);
  });

  group('another action than Undo', () {
    testWidgets('has no fill, and goes after 4 s', (tester) async {
      var openCount = 0;
      final page = await showPage(tester);
      showAppSnackBar(
        page,
        message: 'Created “Rainy”',
        action: (label: 'Open', onPressed: () => openCount++),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(fill, findsNothing);
      expect(find.byType(UndoPill), findsNothing);
      await tester.tap(find.text('Open'));
      expect(openCount, 1);
      await pumpMessage(tester);

      showAppSnackBar(page, message: 'Again', action: (label: 'Open', onPressed: () {}));
      await tester.pumpAndSettle();
      await tester.pump(AppMotion.snackbarVisible);
      await tester.pumpAndSettle();
      expect(find.text('Again'), findsNothing);
    });

    testWidgets('can not be Undo', (tester) async {
      final page = await showPage(tester);
      expect(
        () => showAppSnackBar(page, message: removed, action: (label: 'Undo', onPressed: () {})),
        throwsAssertionError,
      );
    });
  });

  group('an Undo that failed', () {
    late bool isFull;
    setUp(() => isFull = true);

    Future<void> undo() async {
      // As every write does, it fails later, not within the tap.
      await Future<void>.delayed(const Duration(milliseconds: 20));
      if (isFull) throw const FileSystemException('No space left on device');
      undoCount++;
    }

    Future<void> tapUndo(WidgetTester tester) async {
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
    }

    testWidgets('is told until Try again works: making room takes a while', (tester) async {
      showAppSnackBar(await showPage(tester), message: removed, onUndo: undo);
      await tester.pump();
      await tapUndo(tester);

      await tester.pump(const Duration(minutes: 5));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Try again'), findsOneWidget, reason: 'still full');

      isFull = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(undoCount, 1);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('a sideways swipe sends the message away', (tester) async {
      showAppSnackBar(await showPage(tester), message: removed, onUndo: undo);
      await tester.pump();
      await tapUndo(tester);

      await tester.drag(find.text('Couldn’t undo.'), const Offset(500, 0));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  testWidgets('a page that opens over it goes on with the fill, and so does Back', (tester) async {
    await showRemoved(tester);
    await tester.pump(seconds * 0.4);
    navigatorKey.currentState!.push(
      PageRouteBuilder<void>(
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (_, _, _) => const Scaffold(body: Text('second page')),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(used(tester), closeTo(0.4, 0.02));
    final finger = await tester.startGesture(tester.getCenter(find.text(removed)));
    await tester.pump(seconds);
    await finger.up();
    await tester.pump();
    await tester.pump(seconds * 0.2);
    navigatorKey.currentState!.pop();
    await tester.pump();
    await tester.pump();
    expect(used(tester), closeTo(0.6, 0.02));
  });

  group('over a sheet', () {
    late SheetMessage message;
    late ScaffoldMessengerState pageMessenger;

    Future<void> showOverSheet(WidgetTester tester, {UndoAction? onUndo}) async {
      final page = await showPage(tester);
      pageMessenger = ScaffoldMessenger.of(page);
      message = SheetMessage();
      showModalBottomSheet<void>(
        context: page,
        builder: (_) => SheetMessageScope(
          message: message,
          child: const SizedBox(height: 300, child: Text('sheet')),
        ),
      );
      await tester.pumpAndSettle();
      showSnackBarOverSheet(
        tester.element(find.text('sheet')),
        message: removed,
        onUndo: onUndo ?? () => undoCount++,
      );
      await tester.pump();
      await tester.pump();
    }

    testWidgets('it fills up, and on the page it goes on from there', (tester) async {
      await showOverSheet(tester);
      await tester.pump(seconds * 0.6);
      expect(used(tester), closeTo(0.6, 0.01));
      navigatorKey.currentState!.pop();
      message.moveToPage(pageMessenger);
      await tester.pump();
      await tester.pump();
      expect(used(tester), closeTo(0.6, 0.02));
      await tester.pump(seconds * 0.2);
      expect(used(tester), closeTo(0.8, 0.02));
      await tester.tap(find.byType(UndoPill));
      expect(undoCount, 1);
      await pumpMessage(tester);
      expect(find.text(removed), findsNothing);
    });

    testWidgets('one that failed stays there, and on the page until Try again', (tester) async {
      var isFull = true;
      await showOverSheet(
        tester,
        onUndo: () async {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          if (isFull) throw const FileSystemException('No space left on device');
          undoCount++;
        },
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byType(UndoPill));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      expect(find.text('Try again'), findsOneWidget);

      navigatorKey.currentState!.pop();
      message.moveToPage(pageMessenger);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      isFull = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(undoCount, 1);
    });

    testWidgets('one whose time is over does not come back on the page', (tester) async {
      await showOverSheet(tester);
      await tester.pump(seconds);
      await tester.pump(const Duration(milliseconds: 20));
      message.moveToPage(pageMessenger);
      await pumpMessage(tester);
      expect(find.text(removed), findsNothing);
    });
  });
}
