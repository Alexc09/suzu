import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/delete/delete_undo_card.dart';
import 'package:music_player/core/delete/in_list_undo.dart';
import 'package:music_player/core/delete/undo_countdown_look.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/core/theme/app_colors.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_motion.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';

import '../glass/glass_test_kit.dart';
import '../ui_test_kit.dart';

/// The strip in the place of a deleted song: it fills and goes as the Undo cards do, also when its
/// list scrolls it away.
void main() {
  setUpAll(loadAppFonts);

  const stay = AppMotion.deleteUndoCard;
  const listKey = 'library';
  const songCount = 100;
  const deletedId = 3;
  const rowHeight = 56.0;
  final scroll = ScrollController();

  late int undoCount;
  setUp(() => undoCount = 0);

  final strip = find.byType(InListUndoStrip);
  final fill = find.byWidgetPredicate(
    (widget) => widget is CustomPaint && widget.painter is UndoFillPainter,
  );

  double used(WidgetTester tester) =>
      (tester.widget<CustomPaint>(fill).painter! as UndoFillPainter).elapsed.value;

  /// A long list from which song 3 was just deleted.
  Future<void> showList(
    WidgetTester tester, {
    String title = 'Paper Lanterns',
    double textScale = 1,
    bool disableAnimations = false,
    Size size = phoneSize,
    Duration undoStay = stay,
  }) async {
    usePhoneWindow(tester, size: size);
    final before = [for (var id = 0; id < songCount; id++) id];
    final shown = [...before]..remove(deletedId);
    await tester.pumpWidget(
      ProviderScope(
        child: themedApp(
          Consumer(
            builder: (context, ref, _) {
              final rows = SongListWithStrip.of(ref, listKey, shown);
              return ListView.builder(
                controller: scroll,
                itemCount: rows.itemCount,
                itemBuilder: (_, index) => rows.isStrip(index)
                    ? InListUndoStrip(undo: ref.watch(inListUndoProvider)!)
                    : SizedBox(height: rowHeight, child: Text('Song ${rows.songIndex(index)}')),
              );
            },
          ),
          textScale: textScale,
          disableAnimations: disableAnimations,
          undoStay: undoStay,
        ),
      ),
    );
    ProviderScope.containerOf(tester.element(find.byType(ListView)))
        .read(inListUndoProvider.notifier)
        .show(
          InListUndo(
            listKey: listKey,
            songIdsBefore: before,
            songId: deletedId,
            title: title,
            onUndo: () => undoCount++,
          ),
        );
    await tester.pump();
  }

  Future<void> scrollTo(WidgetTester tester, double offset) async {
    scroll.jumpTo(offset);
    // The strip looks where it is once the list is laid out, and rebuilds in the next frame.
    await tester.pump();
    await tester.pump();
  }

  testWidgets('half filled at half time, gone after 5 s', (tester) async {
    await showList(tester);
    expect(used(tester), 0);
    await tester.pump(stay * 0.5);
    expect(used(tester), closeTo(0.5, 0.01));
    expect(
      tester.renderObject(fill),
      paints
        ..clipRRect()
        ..rect(
          rect: Rect.fromLTWH(0, 0, tester.getSize(fill).width / 2, tester.getSize(fill).height),
        ),
    );
    await tester.pump(stay * 0.48);
    expect(strip, findsOneWidget);
    await tester.pump(stay * 0.03);
    await tester.pump();
    expect(strip, findsNothing);
    expect(undoCount, 0);
  });

  testWidgets('it is drawn as glass, like the Undo cards', (tester) async {
    usePhoneWindow(tester);
    final engine = readyEngine();
    await startEngine(tester, engine);
    final undo = InListUndo(
      listKey: listKey,
      songIdsBefore: const [deletedId],
      songId: deletedId,
      title: 'Paper Lanterns',
      onUndo: () {},
    );
    await tester.pumpWidget(
      ProviderScope(
        child: GlassHost(
          engine: engine,
          child: themedApp(
            GlassScope(
              child: ListView(
                children: [
                  InListUndoStrip(undo: undo),
                  const Text('Song 4'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(paneOf(tester, find.byType(UndoPill)).isDrawnAsGlass, isTrue);
    expect(tester.widget<GlassPane>(find.byType(GlassPane)).kind, GlassKind.timedUndo);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('it is 52 high, its Undo is the pill of the cards and puts the song back once', (
    tester,
  ) async {
    await showList(tester);
    await tester.pump(AppMotion.standard.settleDuration);
    expect(tester.getSize(strip).height, 52);
    expect(tester.getSize(find.byType(UndoPill)).height, 44);
    expect(find.bySemanticsLabel('Undo: put back Paper Lanterns'), findsOneWidget);
    await tester.tap(find.byType(UndoPill));
    await tester.pump();
    expect(undoCount, 1);
    expect(strip, findsNothing);
  });

  testWidgets('a longer time to act: the fill and the strip take that long', (tester) async {
    await showList(tester, undoStay: stay * 6);
    await tester.pump(stay * 3);
    expect(used(tester), closeTo(0.5, 0.01));
    await tester.pump(stay * 2.9);
    expect(strip, findsOneWidget);
    await tester.pump(stay * 0.2);
    await tester.pump();
    expect(strip, findsNothing);
  });

  testWidgets('it waits while touched', (tester) async {
    await showList(tester);
    await tester.pump(stay * 0.4);
    final finger = await tester.startGesture(tester.getCenter(find.byIcon(AppIcons.delete)));
    await tester.pump(stay * 2);
    expect(used(tester), closeTo(0.4, 0.01));
    await finger.up();
    await tester.pump();
    await tester.pump(stay * 0.61);
    await tester.pump();
    expect(strip, findsNothing);
  });

  for (final (name, offset) in [
    ('just past the edge, where the list keeps it', rowHeight * 6),
    ('far away, where the list drops it', rowHeight * 60),
  ]) {
    testWidgets('scrolled $name: the time waits, and goes on when it is back', (tester) async {
      await showList(tester);
      await tester.pump(stay * 0.4);
      await scrollTo(tester, offset);
      await tester.pump(stay * 3);
      await scrollTo(tester, 0);
      expect(used(tester), closeTo(0.4, 0.02));
      expect(tester.getSize(strip).height, 52, reason: 'it does not grow in again');
      await tester.pump(stay * 0.5);
      expect(strip, findsOneWidget);
      await tester.pump(stay * 0.15);
      await tester.pump();
      expect(strip, findsNothing);
    });
  }

  testWidgets('partly in sight, the time runs', (tester) async {
    await showList(tester);
    await scrollTo(tester, rowHeight * 3 + 20);
    await tester.pump(stay * 0.5);
    expect(used(tester), closeTo(0.5, 0.02));
  });

  testWidgets('Remove animations: 5 s all the same, in steps', (tester) async {
    await showList(tester, disableAnimations: true);
    await tester.pump(stay * 0.9);
    expect(strip, findsOneWidget);
    expect((tester.widget<CustomPaint>(fill).painter! as UndoFillPainter).isStepped, isTrue);
    await tester.pump(stay * 0.11);
    await tester.pump();
    expect(strip, findsNothing);
  });

  for (final size in [phoneSize, const Size(320, 640)]) {
    testWidgets('200% text, ${size.width.round()} wide: it grows, and words and Undo both show', (
      tester,
    ) async {
      await showList(
        tester,
        title: 'A Long Walk Home Through the Rain',
        textScale: largeTextScale,
        size: size,
      );
      await tester.pump(AppMotion.standard.settleDuration);
      expect(tester.takeException(), isNull);
      final box = tester.getRect(strip);
      final words = tester.getRect(
        find.textContaining('Deleted “A Long Walk', findRichText: true).first,
      );
      expect(box.height, greaterThan(52));
      expect(words.width, greaterThan(size.width * 0.4));
      expect(words.height, greaterThan(50), reason: 'two lines');
      final pill = tester.getRect(find.byType(UndoPill));
      expect(box.contains(pill.topLeft) && box.contains(pill.bottomRight), isTrue);
      expect(pill.overlaps(words), isFalse);
    });
  }

  for (final brightness in Brightness.values) {
    for (final theme in AppThemeChoice.values) {
      test('the words keep 4.5:1 on the filled part: $theme, $brightness', () {
        final data = buildAppTheme(theme, brightness);
        final colors = data.colorScheme;
        final filled = Color.alphaBlend(
          colors.primary.withValues(alpha: UndoFillPainter.opacity),
          GlassKind.timedUndo.solidColor(colors, data.extension<AppColors>()!),
        );
        final lights = [colors.onSurface.computeLuminance(), filled.computeLuminance()]..sort();
        expect((lights.last + 0.05) / (lights.first + 0.05), greaterThan(4.5));
      });
    }
  }

  group('after the last row of a list scrolled to its end, with bars over its bottom', () {
    const barsHeight = 140.0;

    late VoidCallback putBack;

    /// The list as it is when the song has gone and its strip has not come yet, then the strip.
    /// [beforeEnd]: how far the list is from its end then; [spaceBelow]: empty space below its last row.
    Future<void> deleteLastSong(
      WidgetTester tester, {
      bool disableAnimations = false,
      double beforeEnd = 0,
      double spaceBelow = 0,
    }) async {
      usePhoneWindow(tester);
      final before = [for (var id = 0; id < songCount; id++) id];
      final songs = ValueNotifier([...before]..removeLast());
      addTearDown(songs.dispose);
      putBack = () => songs.value = before;
      await tester.pumpWidget(
        ProviderScope(
          child: themedApp(
            disableAnimations: disableAnimations,
            ValueListenableBuilder(
              valueListenable: songs,
              builder: (_, shown, _) => Consumer(
                builder: (context, ref, _) {
                  final rows = SongListWithStrip.of(ref, listKey, shown);
                  return MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(padding: const EdgeInsets.only(bottom: barsHeight)),
                    child: ListView.builder(
                      controller: scroll,
                      padding: EdgeInsets.only(bottom: barsHeight + spaceBelow),
                      itemCount: rows.itemCount,
                      itemBuilder: (_, index) => rows.isStrip(index)
                          ? InListUndoStrip(undo: ref.watch(inListUndoProvider)!)
                          : SizedBox(
                              height: rowHeight,
                              child: Text('Song ${rows.songIndex(index)}'),
                            ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );
      scroll.jumpTo(scroll.position.maxScrollExtent);
      await tester.pumpAndSettle();
      scroll.jumpTo(scroll.position.maxScrollExtent - beforeEnd);
      await tester.pump();
      ProviderScope.containerOf(tester.element(find.byType(ListView)))
          .read(inListUndoProvider.notifier)
          .show(
            InListUndo(
              listKey: listKey,
              songIdsBefore: before,
              songId: before.last,
              title: 'Paper Lanterns',
              onUndo: () => undoCount++,
            ),
          );
      await tester.pump();
      await tester.pump();
    }

    double hiddenPart(WidgetTester tester, {Finder? of}) =>
        tester.getBottomLeft(of ?? strip).dy -
        (tester.getBottomLeft(find.byType(ListView)).dy - barsHeight);

    testWidgets('the strip scrolls clear of the bars', (tester) async {
      await deleteLastSong(tester);
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(hiddenPart(tester), moreOrLessEquals(0, epsilon: 1));
    });

    testWidgets('at once with animations off', (tester) async {
      await deleteLastSong(tester, disableAnimations: true);

      expect(hiddenPart(tester), moreOrLessEquals(0, epsilon: 1));
    });

    testWidgets('and stays where the user scrolls it afterwards', (tester) async {
      await deleteLastSong(tester, disableAnimations: true);
      final away = scroll.offset - 60;
      scroll.jumpTo(away);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 400));

      expect(scroll.offset, away);
    });

    final lastRow = find.ancestor(
      of: find.text('Song ${songCount - 1}'),
      matching: find.byWidgetPredicate(
        (widget) => widget is SizedBox && widget.height == rowHeight,
      ),
    );

    for (final disableAnimations in [false, true]) {
      testWidgets('after Undo the row that comes back later is clear of the bars too, '
          'animations ${disableAnimations ? 'off' : 'on'}', (tester) async {
        await deleteLastSong(tester, disableAnimations: disableAnimations);
        await tester.pump(AppMotion.standard.settleDuration * 2);
        await tester.tap(find.byType(UndoPill));
        await tester.pump();
        await tester.pump(const Duration(seconds: 3));
        expect(lastRow, findsNothing);
        putBack();
        await tester.pump();
        await tester.pumpAndSettle();
        expect(hiddenPart(tester, of: lastRow), moreOrLessEquals(0, epsilon: 1));
      });
    }

    for (final (beforeEnd, spaceBelow) in [(0.0, 12.0), (10.0, 0.0), (30.0, 12.0), (60.0, 24.0)]) {
      testWidgets('after Undo too when the list was $beforeEnd before its end, '
          'with $spaceBelow of space below its rows', (tester) async {
        await deleteLastSong(tester, beforeEnd: beforeEnd, spaceBelow: spaceBelow);
        await tester.pump(AppMotion.standard.settleDuration * 2);
        expect(hiddenPart(tester), lessThanOrEqualTo(1));
        await tester.tap(find.byType(UndoPill));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        putBack();
        await tester.pump();
        await tester.pumpAndSettle();
        expect(hiddenPart(tester, of: lastRow), lessThanOrEqualTo(1));
      });
    }

    testWidgets('after Undo a list that was scrolled away meanwhile stays there', (tester) async {
      await deleteLastSong(tester, disableAnimations: true);
      await tester.tap(find.byType(UndoPill));
      await tester.pump();
      final away = scroll.offset - 200;
      scroll.jumpTo(away);
      await tester.pump();
      putBack();
      await tester.pumpAndSettle();
      expect(scroll.offset, away);
    });
  });
}
