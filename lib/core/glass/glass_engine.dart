import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

/// Whether this phone can draw glass.
enum GlassReadiness {
  /// Shaders are still loading: pieces are solid for the first moments after the app starts.
  starting,
  ready,

  /// No Impeller on Vulkan, or a shader or picture failed: pieces stay solid.
  unavailable,
}

/// The loaded shader programs. They live as long as the app: the engine keeps them anyway.
class GlassPrograms {
  const GlassPrograms({required this.levels, required this.pane, required this.lens});

  final ui.FragmentProgram levels;
  final ui.FragmentProgram pane;
  final ui.FragmentProgram lens;

  static Future<GlassPrograms> load() async => GlassPrograms(
    levels: await ui.FragmentProgram.fromAsset('shaders/glass_levels.frag'),
    pane: await ui.FragmentProgram.fromAsset('shaders/glass_pane.frag'),
    lens: await ui.FragmentProgram.fromAsset('shaders/glass_lens.frag'),
  );
}

/// Loads the glass shaders, checks that this phone can draw them, and draws each one once unseen:
/// the first use of a shader builds its GPU program (about 10 ms each on a Galaxy S23 Ultra), which
/// would otherwise fall into the first scroll.
///
/// The first [GlassScope] starts it after its first frame, so it never delays the app's start.
class GlassEngine extends ChangeNotifier {
  GlassEngine({
    Future<GlassPrograms> Function()? loadPrograms,
    bool Function()? isImpeller,
    Future<bool> Function()? isFastBackend,
  }) : _loadPrograms = loadPrograms ?? GlassPrograms.load,
       _isImpeller = isImpeller ?? _usesImpeller,
       _isFastBackend = isFastBackend ?? _usesVulkanOrMetal;

  /// The app's engine. Tests swap it.
  static GlassEngine instance = GlassEngine();

  final Future<GlassPrograms> Function() _loadPrograms;
  final bool Function() _isImpeller;
  final Future<bool> Function() _isFastBackend;

  GlassReadiness get readiness => _readiness;
  GlassReadiness _readiness = GlassReadiness.starting;

  /// Null until [readiness] is ready.
  GlassPrograms? get programs => _readiness == GlassReadiness.ready ? _programs : null;
  GlassPrograms? _programs;

  Future<void>? _start;

  /// Safe to call often: the work is done once.
  Future<void> start() => _start ??= _load();

  Future<void> _load() async {
    if (!_isImpeller()) return _become(GlassReadiness.unavailable);
    try {
      if (!await _isFastBackend()) return _become(GlassReadiness.unavailable);
      final programs = _programs = await _loadPrograms();
      await _warmUp(programs);
    } on Object catch (error) {
      return fail(error);
    }
    if (_readiness == GlassReadiness.starting) _become(GlassReadiness.ready);
  }

  /// Glass could not be drawn: every piece becomes solid for the rest of this run.
  void fail(Object error) {
    debugPrint('Glass is off, pieces are solid: $error');
    _become(GlassReadiness.unavailable);
  }

  void _become(GlassReadiness readiness) {
    if (_readiness == readiness) return;
    _readiness = readiness;
    notifyListeners();
  }

  static bool _usesImpeller() => ui.ImageFilter.isShaderFilterSupported;

  static const int _probeSize = 8;
  static const ui.Rect _probeBox = ui.Rect.fromLTWH(0, 0, 8, 8);

  static Future<bool> _usesVulkanOrMetal() async {
    final program = await ui.FragmentProgram.fromAsset('shaders/glass_probe.frag');
    final shader = program.fragmentShader();
    final image = _draw((canvas) => canvas.drawRect(_probeBox, ui.Paint()..shader = shader));
    final bytes = await image.toByteData();
    image.dispose();
    shader.dispose();
    return bytes != null && bytes.getUint8(0) > 127;
  }

  static Future<void> _warmUp(GlassPrograms programs) async {
    final behind = _draw(
      (canvas) => canvas.drawColor(const ui.Color(0xFF808080), ui.BlendMode.src),
    );
    final drawn = _draw((canvas) {
      for (final (program, pictureCount) in [
        (programs.levels, 1),
        (programs.pane, 2),
        (programs.lens, 0),
      ]) {
        final shader = program.fragmentShader();
        for (var i = 0; i < pictureCount; i++) {
          shader.setImageSampler(i, behind, filterQuality: ui.FilterQuality.low);
        }
        canvas.drawRect(_probeBox, ui.Paint()..shader = shader);
        shader.dispose();
      }
    });
    // Comes back only once everything is really drawn.
    await drawn.toByteData();
    behind.dispose();
    drawn.dispose();
  }

  static ui.Image _draw(void Function(ui.Canvas canvas) paint) {
    final recorder = ui.PictureRecorder();
    paint(ui.Canvas(recorder));
    final picture = recorder.endRecording();
    final image = picture.toImageSync(_probeSize, _probeSize);
    picture.dispose();
    return image;
  }
}
