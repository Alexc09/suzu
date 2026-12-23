import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/core/theme/app_motion.dart';
import 'package:music_player/core/widgets/ai_tag_chip.dart';
import 'package:music_player/core/widgets/app_bottom_nav.dart';
import 'package:music_player/core/widgets/app_menu.dart';
import 'package:music_player/core/widgets/app_top_bar.dart';
import 'package:music_player/core/widgets/mini_player.dart';
import 'package:music_player/core/widgets/song_cover.dart';
import 'package:music_player/core/widgets/song_row.dart';
import 'package:music_player/core/widgets/undo_snackbar.dart';

import '../ui_test_kit.dart';
import 'sample_widgets.dart';

void main() {
  setUpAll(loadAppFonts);

  group('every shared widget lays out without overflow and meets tap-target guidelines', () {
    for (final variant in themeVariants) {
      for (final entry in sharedWidgetSamples.entries) {
        testWidgets('${entry.key} · ${variant.name}', (tester) async {
          usePhoneWindow(tester);
          await tester.pumpWidget(
            themedApp(
              SingleChildScrollView(child: entry.value()),
              brightness: variant.brightness,
              textScale: variant.textScale,
              disableAnimations: true,
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
          await expectAccessibleTapTargets(tester);
        });
      }
    }
  });

  testWidgets('song row: unknown artist, playing bars, and a labelled menu button', (tester) async {
    var menuTaps = 0;
    var rowTaps = 0;
    await tester.pumpWidget(
      themedApp(
        SongRow(
          title: 'Morning Light',
          artist: '  ',
          duration: const Duration(minutes: 3, seconds: 16),
          cover: sampleCover,
          isNowPlaying: true,
          onTap: () => rowTaps++,
          onMore: () => menuTaps++,
        ),
        disableAnimations: true,
      ),
    );
    expect(find.text('Unknown artist'), findsOneWidget);
    expect(find.text('3:16'), findsNothing, reason: 'the playing bars replace the duration');
    await tester.tap(find.byTooltip('More for Morning Light'));
    await tester.tap(find.text('Morning Light'));
    expect(menuTaps, 1);
    expect(rowTaps, 1);
  });

  testWidgets('AI tag chip words follow the confidence', (tester) async {
    await tester.pumpWidget(themedApp(sharedWidgetSamples['AI tag chips']!()));
    final handle = tester.ensureSemantics();
    expect(find.bySemanticsLabel('Sounds like: Pop · K-pop'), findsOneWidget);
    expect(find.bySemanticsLabel('Maybe Pop'), findsOneWidget);
    expect(find.bySemanticsLabel('Style: unsure'), findsOneWidget);
    expect(find.bySemanticsLabel('Sounds like: K-pop. Fixed by you'), findsOneWidget);
    handle.dispose();
    expect(
      tester.getSize(find.byType(AiTagChip).first).height,
      greaterThanOrEqualTo(48),
      reason: 'the 32 dp chip gets an invisible 8 dp above and below',
    );
  });

  testWidgets('a long mix chip says "Mix", unless the user fixed the style', (tester) async {
    Widget chip(AiTagConfidence confidence) =>
        AiTagChip(confidence: confidence, styleNames: const ['Ambient', 'Jazz'], isMix: true);
    await tester.pumpWidget(
      themedApp(
        Column(
          children: [
            chip(AiTagConfidence.sure),
            chip(AiTagConfidence.maybe),
            chip(AiTagConfidence.fixedByYou),
          ],
        ),
      ),
    );
    expect(find.text('Mix · Ambient'), findsOneWidget);
    expect(find.text('Mix of many songs'), findsOneWidget);
    expect(find.text('Sounds like: Ambient · Jazz'), findsOneWidget);
  });

  testWidgets('a list has Search in its top bar, and ⋮ only with choices of its own', (
    tester,
  ) async {
    await tester.pumpWidget(themedApp(const AppTopBar(buttons: TopBarButtons.list)));
    expect(find.byTooltip('Search'), findsOneWidget);
    expect(find.byTooltip('More options'), findsNothing);
    expect(find.byTooltip('Back'), findsNothing);
  });

  testWidgets('⋮ has the page\'s own choices first, then Rescan library, Stats and Settings', (
    tester,
  ) async {
    var rescans = 0;
    await tester.pumpWidget(
      themedApp(
        AppTopBarHost(
          onRescan: (_) => rescans++,
          child: AppTopBar(
            buttons: TopBarButtons.main,
            menuEntries: [AppMenuItem(icon: Icons.add, label: 'Own', onSelected: () {})],
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('More options'));
    await tester.pumpAndSettle();
    final labels = tester
        .widgetList<AppMenuChoice>(find.byType(AppMenuChoice))
        .map((choice) => choice.item.label);
    expect(labels, ['Own', 'Rescan library', 'Stats', 'Settings']);
    await tester.tap(find.text('Rescan library'));
    await tester.pumpAndSettle();
    expect(rescans, 1);
  });

  testWidgets('bottom navigation reports taps and marks the selected tab', (tester) async {
    final taps = <int>[];
    await tester.pumpWidget(
      themedApp(
        AppBottomNav(labels: const ['Home', 'Library'], selectedIndex: 1, onSelected: taps.add),
      ),
    );
    await tester.tap(find.text('Home'));
    await tester.tap(find.text('Library'));
    expect(taps, [0, 1]);
    final handle = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.bySemanticsLabel('Library')),
      isSemantics(label: 'Library', isButton: true, isSelected: true),
    );
    handle.dispose();
  });

  testWidgets('nothing shows while a word of the bottom bar is pressed or held', (tester) async {
    await tester.pumpWidget(
      themedApp(
        AppBottomNav(labels: const ['Home', 'Library'], selectedIndex: 1, onSelected: (_) {}),
      ),
    );
    final words = tester.widgetList<InkWell>(find.byType(InkWell));
    expect(words, hasLength(2));
    for (final word in words) {
      for (final state in [WidgetState.pressed, WidgetState.hovered]) {
        expect(word.overlayColor!.resolve({state}), Colors.transparent);
      }
    }
  });

  group('mini player', () {
    Future<List<String>> pumpAndSwipe(WidgetTester tester, Offset drag) async {
      final calls = <String>[];
      usePhoneWindow(tester);
      await tester.pumpWidget(
        themedApp(
          Padding(
            padding: const EdgeInsets.all(12),
            child: MiniPlayer(
              state: miniPlayerSample,
              progress: miniPlayerSampleProgress,
              onOpen: () => calls.add('open'),
              onPlayPause: () => calls.add('play'),
              onSkipNext: () => calls.add('next'),
              onSkipPrevious: () => calls.add('previous'),
            ),
          ),
        ),
      );
      await tester.drag(find.byType(MiniPlayer), drag);
      await tester.pumpAndSettle();
      return calls;
    }

    testWidgets('swipe left past 28% skips to the next song', (tester) async {
      expect(await pumpAndSwipe(tester, const Offset(-200, 0)), ['next']);
    });

    testWidgets('swipe right past 28% goes to the previous song', (tester) async {
      expect(await pumpAndSwipe(tester, const Offset(200, 0)), ['previous']);
    });

    // Without a speed from Flutter: the finger rested first, or the screen was busy before the lift.
    for (final (name, startMs, busyMs) in [('after a rest', 60, 0), ('on a busy screen', 8, 50)]) {
      testWidgets('a swipe that comes as two moves $name counts from the first one', (
        tester,
      ) async {
        var skips = 0;
        usePhoneWindow(tester);
        await tester.pumpWidget(
          themedApp(
            MiniPlayer(
              state: miniPlayerSample,
              progress: miniPlayerSampleProgress,
              onOpen: () {},
              onPlayPause: () {},
              onSkipNext: () => skips++,
              onSkipPrevious: () {},
            ),
          ),
        );
        final finger = await tester.startGesture(tester.getCenter(find.byType(MiniPlayer)));
        await finger.moveBy(const Offset(-90, 0), timeStamp: Duration(milliseconds: startMs));
        await finger.moveBy(const Offset(-60, 0), timeStamp: Duration(milliseconds: startMs + 8));
        await tester.pump(Duration(milliseconds: busyMs));
        await finger.up(timeStamp: Duration(milliseconds: startMs + 12));
        await tester.pumpAndSettle();
        expect(skips, 1);
      });
    }

    for (final (distance, call) in [(-180.0, 'next'), (180.0, 'previous')]) {
      testWidgets('a swipe that comes as one single move goes to the $call song', (tester) async {
        final calls = <String>[];
        usePhoneWindow(tester);
        await tester.pumpWidget(
          themedApp(
            MiniPlayer(
              state: miniPlayerSample,
              progress: miniPlayerSampleProgress,
              onOpen: () => calls.add('open'),
              onPlayPause: () {},
              onSkipNext: () => calls.add('next'),
              onSkipPrevious: () => calls.add('previous'),
            ),
          ),
        );
        final finger = await tester.startGesture(tester.getCenter(find.byType(MiniPlayer)));
        await finger.moveBy(Offset(distance, 0), timeStamp: const Duration(milliseconds: 60));
        await finger.up(timeStamp: const Duration(milliseconds: 90));
        await tester.pumpAndSettle();
        expect(calls, [call]);
      });
    }

    testWidgets('a short slow drag does not skip', (tester) async {
      final calls = <String>[];
      usePhoneWindow(tester);
      await tester.pumpWidget(
        themedApp(
          MiniPlayer(
            state: miniPlayerSample,
            progress: miniPlayerSampleProgress,
            onOpen: () {},
            onPlayPause: () {},
            onSkipNext: () => calls.add('next'),
            onSkipPrevious: () => calls.add('previous'),
          ),
        ),
      );
      await tester.timedDrag(
        find.byType(MiniPlayer),
        const Offset(-40, 0),
        const Duration(seconds: 1),
      );
      await tester.pumpAndSettle();
      expect(calls, isEmpty);
    });

    testWidgets('is a 64 high capsule with a round 48 cover, squashed while pressed', (
      tester,
    ) async {
      await tester.pumpWidget(themedApp(sharedWidgetSamples['mini player']!()));
      final capsule = find.descendant(
        of: find.byType(MiniPlayer),
        matching: find.byType(GlassPane),
      );
      expect(tester.widget<GlassPane>(capsule).kind, GlassKind.miniPlayer);
      expect(tester.getSize(capsule).height, 64);
      final cover = tester.widget<SongCover>(
        find.descendant(of: capsule, matching: find.byType(SongCover)),
      );
      expect((cover.size, cover.radius), (48, 24));

      final rest = tester.getRect(capsule);
      final press = await tester.startGesture(tester.getCenter(capsule));
      await tester.pump(kPressTimeout);
      await tester.pump(const Duration(milliseconds: 120));
      final pressed = tester.getRect(capsule);
      expect(pressed.width / rest.width, moreOrLessEquals(1.02, epsilon: 0.001));
      expect(pressed.height / rest.height, moreOrLessEquals(0.93, epsilon: 0.001));
      await press.up();
      await tester.pumpAndSettle();
      expect(tester.getRect(capsule).height, moreOrLessEquals(rest.height, epsilon: 0.1));
    });

    testWidgets('a swipe moves the song, not the capsule', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(themedApp(sharedWidgetSamples['mini player']!()));
      final capsule = find.descendant(
        of: find.byType(MiniPlayer),
        matching: find.byType(GlassPane),
      );
      final capsuleAtRest = tester.getRect(capsule);
      final titleAtRest = tester.getTopLeft(find.text('Morning Light')).dx;
      final drag = await tester.startGesture(tester.getCenter(capsule));
      await drag.moveBy(const Offset(-30, 0));
      await drag.moveBy(const Offset(-30, 0));
      await tester.pump();
      expect(tester.getTopLeft(find.text('Morning Light')).dx, lessThan(titleAtRest - 25));
      await drag.up();
      await tester.pumpAndSettle();
      expect(tester.getRect(capsule).left, moreOrLessEquals(capsuleAtRest.left, epsilon: 0.1));
      expect(tester.getTopLeft(find.text('Morning Light')).dx, titleAtRest);
    });

    testWidgets('a tap so quick that the squash has not started still ends at the normal size', (
      tester,
    ) async {
      await tester.pumpWidget(themedApp(sharedWidgetSamples['mini player']!()));
      final cover = find.descendant(of: find.byType(MiniPlayer), matching: find.byType(SongCover));
      final atRest = tester.getRect(cover);
      await tester.tap(find.text(miniPlayerSample.title)); // Down and up with no frame in between.
      await tester.pumpAndSettle();
      expect(tester.getRect(cover), rectMoreOrLessEquals(atRest, epsilon: 0.1));
    });

    testWidgets('tap opens Now playing; the play button plays', (tester) async {
      final calls = <String>[];
      await tester.pumpWidget(
        themedApp(
          MiniPlayer(
            state: miniPlayerSample,
            progress: miniPlayerSampleProgress,
            onOpen: () => calls.add('open'),
            onPlayPause: () => calls.add('play'),
            onSkipNext: () => calls.add('next'),
            onSkipPrevious: () => calls.add('previous'),
          ),
        ),
      );
      await tester.tap(find.text('Morning Light'));
      await tester.tap(find.byTooltip('Play'));
      expect(calls, ['open', 'play']);
    });
  });

  testWidgets('snackbar shows the message and Undo calls back', (tester) async {
    var undone = false;
    await tester.pumpWidget(
      themedApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                showAppSnackBar(context, message: 'Row hidden', onUndo: () => undone = true),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.text('Row hidden'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    expect(undone, isTrue);
  });

  // Flutter 3.44 keeps a SnackBar with an action on screen forever unless `persist` is false
  // (review R1-B01: "Added to the end of the queue · Undo" stayed over 60 s).
  testWidgets('a snackbar with Undo hides after its 4 s', (tester) async {
    await tester.pumpWidget(
      themedApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showAppSnackBar(context, message: 'Row hidden', onUndo: () {}),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.text('Row hidden'), findsOneWidget);
    await tester.pump(AppMotion.snackbarVisible);
    await tester.pumpAndSettle();
    expect(find.text('Row hidden'), findsNothing);
  });

  testWidgets('a snackbar with Undo stays while a screen reader is on', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      accessibleNavigation: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(
      themedApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showAppSnackBar(context, message: 'Row hidden', onUndo: () {}),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    await tester.pump(AppMotion.snackbarVisible * 3);
    await tester.pumpAndSettle();
    expect(find.text('Row hidden'), findsOneWidget);
  });
}
