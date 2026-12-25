import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/slide_frame_rate.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/platform/fake_frame_rate_service.dart';

/// The app's page slide with the observer on its navigator.
class _Pages {
  final FakeFrameRateService service = FakeFrameRateService();
  late final SlideFrameRate frameRate = SlideFrameRate(service);
  final GlobalKey<NavigatorState> _key = GlobalKey();

  NavigatorState get navigator => _key.currentState!;
  bool get isWished => service.isHighRateWished;

  Future<void> pump(WidgetTester tester, {bool isMotionReduced = false}) async {
    addTearDown(frameRate.dispose);
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(disableAnimations: isMotionReduced),
        child: MaterialApp(
          navigatorKey: _key,
          navigatorObservers: [SlideFrameRateObserver(frameRate)],
          theme: buildAppTheme(AppThemeChoice.system, Brightness.light),
          home: const Scaffold(body: Text('Home')),
        ),
      ),
    );
  }

  MaterialPageRoute<void> route() =>
      MaterialPageRoute<void>(builder: (context) => const Scaffold(body: Text('Search')));
}

const _halfWay = Duration(milliseconds: 80);

void _goTo(WidgetTester tester, List<AppLifecycleState> states) =>
    states.forEach(tester.binding.handleAppLifecycleStateChanged);

const _toBackground = [
  AppLifecycleState.inactive,
  AppLifecycleState.hidden,
  AppLifecycleState.paused,
];
const _toFront = [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed];

void main() {
  testWidgets('the first page asks for nothing', (tester) async {
    final pages = _Pages();
    await pages.pump(tester);
    await tester.pumpAndSettle();
    expect(pages.service.wishes, 0);
  });

  testWidgets('wished from the first moment of opening and of closing, and given back at the end', (
    tester,
  ) async {
    final pages = _Pages();
    await pages.pump(tester);
    pages.navigator.push(pages.route());
    expect(pages.isWished, isTrue);
    await tester.pumpAndSettle();
    expect(pages.isWished, isFalse);

    pages.navigator.pop();
    expect(pages.isWished, isTrue);
    await tester.pumpAndSettle();
    expect(pages.isWished, isFalse);
  });

  testWidgets('a sheet counts too', (tester) async {
    final pages = _Pages();
    await pages.pump(tester);
    showModalBottomSheet<void>(
      context: pages.navigator.context,
      builder: (context) => const Text('Sheet'),
    );
    expect(pages.isWished, isTrue);
    await tester.pumpAndSettle();
    expect(pages.isWished, isFalse);
  });

  testWidgets('a page closed while it still opens', (tester) async {
    final pages = _Pages();
    await pages.pump(tester);
    pages.navigator.push(pages.route());
    await tester.pump();
    await tester.pump(_halfWay);
    pages.navigator.pop();
    await tester.pump();
    expect(pages.isWished, isTrue);
    await tester.pumpAndSettle();
    expect(pages.isWished, isFalse);
  });

  testWidgets('a page removed while it still opens', (tester) async {
    final pages = _Pages();
    await pages.pump(tester);
    final route = pages.route();
    pages.navigator.push(route);
    await tester.pump();
    await tester.pump(_halfWay);
    pages.navigator.removeRoute(route);
    await tester.pumpAndSettle();
    expect(pages.isWished, isFalse);
  });

  testWidgets('the whole navigator going away half way', (tester) async {
    final pages = _Pages();
    await pages.pump(tester);
    pages.navigator.push(pages.route());
    await tester.pump(_halfWay);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(pages.isWished, isFalse);
  });

  testWidgets('with two at once the wish stays until the last one stops', (tester) async {
    final pages = _Pages();
    await pages.pump(tester);
    final first = pages.route();
    pages.navigator.push(first);
    await tester.pump();
    await tester.pump(_halfWay);
    final second = pages.route();
    pages.navigator.push(second);
    await tester.pump();
    while (first.animation!.isAnimating) {
      await tester.pump(const Duration(milliseconds: 8));
    }
    expect(second.animation!.isAnimating, isTrue);
    expect(pages.isWished, isTrue);
    await tester.pumpAndSettle();
    expect(pages.isWished, isFalse);
  });

  testWidgets('given back when the app goes to the background half way; no wish there', (
    tester,
  ) async {
    addTearDown(tester.binding.resetInternalState);
    final pages = _Pages();
    await pages.pump(tester);
    _goTo(tester, [AppLifecycleState.resumed]);
    pages.navigator.push(pages.route());
    await tester.pump();
    await tester.pump(_halfWay);
    _goTo(tester, _toBackground);
    expect(pages.isWished, isFalse);

    pages.navigator.pop();
    expect(pages.isWished, isFalse);

    _goTo(tester, _toFront);
    await tester.pumpAndSettle();
    pages.navigator.push(pages.route());
    await tester.pump();
    expect(pages.isWished, isTrue);
    await tester.pumpAndSettle();
    expect(pages.isWished, isFalse);
  });

  testWidgets('no wish with "Remove animations"', (tester) async {
    final pages = _Pages();
    await pages.pump(tester, isMotionReduced: true);
    pages.navigator.push(pages.route());
    await tester.pumpAndSettle();
    pages.navigator.pop();
    await tester.pumpAndSettle();
    expect(pages.service.wishes, 0);
  });
}
