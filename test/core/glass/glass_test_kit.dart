import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/glass/glass_engine.dart';
import 'package:music_player/core/glass/glass_pane.dart';
import 'package:music_player/core/glass/glass_scope.dart';

/// An engine that says yes to every phone and loads the real shaders. `flutter test` draws without
/// Impeller, where the app itself would stay solid.
GlassEngine readyEngine() => GlassEngine(isImpeller: () => true, isFastBackend: () async => true);

/// Starts [engine] outside the test's fake clock: loading and warming up are real work.
Future<void> startEngine(WidgetTester tester, GlassEngine engine) => tester.runAsync(engine.start);

RenderGlassScope scopeOf(WidgetTester tester, Finder finder) =>
    tester.element(finder).findAncestorRenderObjectOfType<RenderGlassScope>()!;

RenderGlassPane paneOf(WidgetTester tester, Finder finder) =>
    tester.element(finder).findAncestorRenderObjectOfType<RenderGlassPane>()!;

/// A page with one coloured box whose colour the test changes, and [glass] over it.
class GlassTestPage extends StatelessWidget {
  const GlassTestPage({super.key, required this.color, required this.glass});

  final ValueNotifier<Color> color;
  final List<Widget> glass;

  @override
  Widget build(BuildContext context) => GlassScope(
    child: Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: ValueListenableBuilder(
              valueListenable: color,
              builder: (_, color, _) => ColoredBox(key: const Key('page'), color: color),
            ),
          ),
        ),
        ...glass,
      ],
    ),
  );
}
