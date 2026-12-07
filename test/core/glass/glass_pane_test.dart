import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/glass/glass_engine.dart';
import 'package:music_player/core/glass/glass_pane.dart';
import 'package:music_player/core/glass/glass_scope.dart';
import 'package:music_player/core/glass/glass_values.dart';

import '../ui_test_kit.dart';
import 'glass_test_kit.dart';

const _red = Color(0xFFFF0000);
const _blue = Color(0xFF0000FF);

void main() {
  late ValueNotifier<Color> page;
  setUp(() => page = ValueNotifier(_red));
  tearDown(() => page.dispose());

  Widget piece(
    String name, {
    GlassKind kind = GlassKind.miniPlayer,
    double top = 100,
    Widget? on,
  }) => Positioned(
    left: 20,
    top: top,
    width: 200,
    height: 64,
    child: GlassPane(
      kind: kind,
      child: SizedBox.expand(key: Key(name), child: on),
    ),
  );

  Future<Color> colorAt(WidgetTester tester, Offset place) async =>
      (await tester.runAsync(() async {
        final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const Key('shot')));
        final image = await boundary.toImage();
        final bytes = (await image.toByteData())!;
        final at = (place.dy.toInt() * image.width + place.dx.toInt()) * 4;
        image.dispose();
        return Color.fromARGB(
          255,
          bytes.getUint8(at),
          bytes.getUint8(at + 1),
          bytes.getUint8(at + 2),
        );
      }))!;

  Future<GlassEngine> pumpPage(
    WidgetTester tester,
    List<Widget> glass, {
    GlassEngine? engine,
    bool isTransparencyReduced = false,
    Widget? over,
  }) async {
    usePhoneWindow(tester, pixelRatio: 1);
    final used = engine ?? readyEngine();
    await startEngine(tester, used);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('shot'),
        child: themedApp(
          GlassHost(
            engine: used,
            isTransparencyReduced: isTransparencyReduced,
            child: Stack(
              children: [
                Positioned.fill(
                  child: GlassTestPage(color: page, glass: glass),
                ),
                ?over,
              ],
            ),
          ),
        ),
      ),
    );
    return used;
  }

  testWidgets('two pieces share one picture, and a page that stands still takes no more', (
    tester,
  ) async {
    await pumpPage(tester, [piece('a'), piece('b', kind: GlassKind.snackbar, top: 300)]);
    final scope = scopeOf(tester, find.byKey(const Key('a')));
    expect(scope.pictureCount, 1);
    expect(paneOf(tester, find.byKey(const Key('a'))).isDrawnAsGlass, isTrue);
    expect(paneOf(tester, find.byKey(const Key('b'))).isDrawnAsGlass, isTrue);

    await tester.pumpAndSettle();
    expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
    expect(scope.pictureCount, 1);
  });

  testWidgets('glass shows the page of the same frame', (tester) async {
    await pumpPage(tester, [piece('a')]);
    final red = await colorAt(tester, const Offset(120, 132));
    expect(red.r, greaterThan(red.b + 0.05));

    page.value = _blue;
    await tester.pump();
    final blue = await colorAt(tester, const Offset(120, 132));
    expect(blue.b, greaterThan(blue.r + 0.05));
  });

  testWidgets('what moves on the glass takes no new picture', (tester) async {
    final word = ValueNotifier('one');
    addTearDown(word.dispose);
    await pumpPage(tester, [
      piece(
        'a',
        on: ValueListenableBuilder(valueListenable: word, builder: (_, text, _) => Text(text)),
      ),
    ]);
    final scope = scopeOf(tester, find.byKey(const Key('a')));
    for (final text in ['two', 'three', 'four']) {
      word.value = text;
      await tester.pump();
    }
    expect(find.text('four'), findsOneWidget);
    expect(scope.pictureCount, 1);
    page.value = _blue;
    await tester.pump();
    expect(scope.pictureCount, 2);
    word.value = 'five';
    await tester.pump();
    expect(scope.pictureCount, 2);
  });

  testWidgets('no picture without a piece on the screen, and the old one is freed', (tester) async {
    final engine = await pumpPage(tester, [piece('a')]);
    final scope = scopeOf(tester, find.byKey(const Key('page')));
    final picture = scope.picture!;
    await pumpPage(tester, [piece('a', top: 2000)], engine: engine);
    expect(picture.isDisposed, isTrue);
    expect(scope.picture, isNull);
    page.value = _blue;
    await tester.pump();
    expect(scope.pictureCount, 1);
  });

  testWidgets('each new picture frees the one before, and leaving frees the last', (tester) async {
    await pumpPage(tester, [piece('a')]);
    final scope = scopeOf(tester, find.byKey(const Key('a')));
    final first = scope.picture!;
    page.value = _blue;
    await tester.pump();
    expect(first.isDisposed, isTrue);
    final second = scope.picture!;
    expect(second.isDisposed, isFalse);
    await tester.pumpWidget(const SizedBox());
    expect(second.isDisposed, isTrue);
  });

  testWidgets('glass over glass: the sheet takes its own picture, the page keeps its one', (
    tester,
  ) async {
    final sheet = piece('sheet', kind: GlassKind.sheet, top: 120);
    final engine = await pumpPage(tester, [piece('bar')]);
    final pageScope = scopeOf(tester, find.byKey(const Key('bar')));
    await pumpPage(tester, [piece('bar')], engine: engine, over: sheet);
    final hostScope = scopeOf(tester, find.byKey(const Key('sheet')));
    expect(hostScope, isNot(same(pageScope)));
    expect(hostScope.pictureCount, 1);
    final pagePictures = pageScope.pictureCount;

    // Only the sheet moves.
    await pumpPage(
      tester,
      [piece('bar')],
      engine: engine,
      over: piece('sheet', kind: GlassKind.sheet, top: 160),
    );
    expect(pageScope.pictureCount, pagePictures);

    // The page under both changes: one picture each.
    final hostPictures = hostScope.pictureCount;
    page.value = _blue;
    await tester.pump();
    expect(pageScope.pictureCount, pagePictures + 1);
    expect(hostScope.pictureCount, hostPictures + 1);
  });

  testWidgets('the sheet closes: the host stops taking pictures', (tester) async {
    final engine = await pumpPage(tester, [piece('bar')], over: piece('sheet'));
    final hostScope = scopeOf(tester, find.byKey(const Key('sheet')));
    expect(hostScope.picture, isNotNull);
    await pumpPage(tester, [piece('bar')], engine: engine);
    expect(hostScope.picture, isNull);
  });

  testWidgets('a moved and scaled piece still shows the place it is over', (tester) async {
    await pumpPage(tester, [
      Positioned(
        left: 0,
        top: 0,
        width: 412,
        height: 400,
        child: const RepaintBoundary(child: ColoredBox(color: _blue)),
      ),
      Transform.translate(
        offset: const Offset(0, 500),
        child: Transform.scale(scale: 0.8, child: Stack(children: [piece('a')])),
      ),
    ]);
    final box = tester.getRect(find.byKey(const Key('a')));
    final shown = await colorAt(tester, box.center);
    expect(shown.r, greaterThan(shown.b + 0.05));
  });

  group('solid', () {
    void expectSolid(WidgetTester tester) {
      expect(paneOf(tester, find.byKey(const Key('a'))).isDrawnAsGlass, isFalse);
      expect(scopeOf(tester, find.byKey(const Key('a'))).pictureCount, 0);
    }

    testWidgets('when the phone reduces transparency, at once and back', (tester) async {
      final engine = await pumpPage(tester, [piece('a')], isTransparencyReduced: true);
      expectSolid(tester);
      final colors = Theme.of(tester.element(find.byKey(const Key('a')))).colorScheme;
      final shown = await colorAt(tester, const Offset(120, 132));
      expect((shown.r - colors.surfaceContainerHigh.r).abs(), lessThan(0.01));
      expect((shown.b - colors.surfaceContainerHigh.b).abs(), lessThan(0.01));

      await pumpPage(tester, [piece('a')], engine: engine);
      expect(paneOf(tester, find.byKey(const Key('a'))).isDrawnAsGlass, isTrue);
    });

    testWidgets('when the phone has no Impeller', (tester) async {
      await pumpPage(tester, [piece('a')], engine: GlassEngine(isImpeller: () => false));
      expectSolid(tester);
    });

    testWidgets('without a host', (tester) async {
      await tester.pumpWidget(themedApp(GlassTestPage(color: page, glass: [piece('a')])));
      expectSolid(tester);
    });

    testWidgets('from the moment drawing fails', (tester) async {
      final engine = await pumpPage(tester, [piece('a')]);
      engine.fail('lost');
      await tester.pump();
      expect(paneOf(tester, find.byKey(const Key('a'))).isDrawnAsGlass, isFalse);
      expect(scopeOf(tester, find.byKey(const Key('a'))).picture, isNull);
    });
  });

  testWidgets('the engine starts after the first frame, and glass follows', (tester) async {
    final engine = readyEngine();
    addTearDown(engine.dispose);
    await tester.pumpWidget(
      themedApp(
        GlassHost(
          engine: engine,
          child: GlassTestPage(color: page, glass: [piece('a')]),
        ),
      ),
    );
    expect(paneOf(tester, find.byKey(const Key('a'))).isDrawnAsGlass, isFalse);
    await tester.runAsync(engine.start);
    await tester.pump();
    expect(paneOf(tester, find.byKey(const Key('a'))).isDrawnAsGlass, isTrue);
  });

  testWidgets('the veil fades in, and takes no picture while it is hidden', (tester) async {
    Widget veil({required bool isShown}) => Positioned(
      left: 0,
      right: 0,
      top: 0,
      height: 120,
      child: GlassVeilPane(
        isShown: isShown,
        child: const SizedBox.expand(key: Key('a')),
      ),
    );
    final engine = await pumpPage(tester, [veil(isShown: false)]);
    final scope = scopeOf(tester, find.byKey(const Key('a')));
    expect(scope.pictureCount, 0);
    await pumpPage(tester, [veil(isShown: true)], engine: engine);
    await tester.pumpAndSettle();
    expect(scope.pictureCount, 1);
  });

  testWidgets('a floating piece catches taps; the veil lets them through', (tester) async {
    var taps = 0;
    await pumpPage(tester, [
      Positioned.fill(
        child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => taps++),
      ),
      const Positioned(
        left: 0,
        top: 0,
        width: 412,
        height: 80,
        child: GlassVeilPane(isShown: true, child: SizedBox.expand()),
      ),
      piece('a'),
    ]);
    await tester.tapAt(const Offset(120, 132));
    expect(taps, 0);
    await tester.tapAt(const Offset(120, 40));
    expect(taps, 1);
  });
}
