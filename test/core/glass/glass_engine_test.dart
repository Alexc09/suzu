import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/glass/glass_engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('without Impeller nothing is loaded and glass is off', (tester) async {
    var loads = 0;
    final engine = GlassEngine(
      isImpeller: () => false,
      loadPrograms: () {
        loads++;
        return GlassPrograms.load();
      },
    );
    await engine.start();
    expect(engine.readiness, GlassReadiness.unavailable);
    expect(engine.programs, isNull);
    expect(loads, 0);
  });

  testWidgets('on OpenGL ES (no Vulkan) glass is off', (tester) async {
    final engine = GlassEngine(isImpeller: () => true, isFastBackend: () async => false);
    await engine.start();
    expect(engine.readiness, GlassReadiness.unavailable);
  });

  testWidgets('a shader that does not load turns glass off', (tester) async {
    final engine = GlassEngine(
      isImpeller: () => true,
      isFastBackend: () async => true,
      loadPrograms: () async => throw Exception('no such shader'),
    );
    await engine.start();
    expect(engine.readiness, GlassReadiness.unavailable);
    expect(engine.programs, isNull);
  });

  testWidgets('loads once, warms up, and then has the shaders', (tester) async {
    var loads = 0;
    final engine = GlassEngine(
      isImpeller: () => true,
      isFastBackend: () async => true,
      loadPrograms: () {
        loads++;
        return GlassPrograms.load();
      },
    );
    expect(engine.readiness, GlassReadiness.starting);
    expect(engine.programs, isNull);
    await tester.runAsync(() => Future.wait([engine.start(), engine.start()]));
    expect(engine.readiness, GlassReadiness.ready);
    expect(engine.programs, isNotNull);
    expect(loads, 1);
  });
}
