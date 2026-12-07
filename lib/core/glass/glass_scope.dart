import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import 'glass_content_record.dart';
import 'glass_engine.dart';
import 'glass_picture.dart';
import 'glass_values.dart';

/// Put once at the root of the app, around its top navigator (`MaterialApp.builder`). It decides
/// between glass and plain surfaces for everything below, and is the [GlassScope] of what opens on
/// the top navigator: menus and sheets, which lie over the glass of the page.
///
/// Without a host every piece is solid.
class GlassHost extends StatefulWidget {
  const GlassHost({
    super.key,
    this.isTransparencyReduced = false,
    this.engine,
    required this.child,
  });

  /// The phone's "reduce transparency" setting. True makes every piece a plain surface.
  final bool isTransparencyReduced;

  /// Null uses [GlassEngine.instance].
  final GlassEngine? engine;
  final Widget child;

  /// The shaders to draw glass with, or null when pieces must be solid.
  static GlassPrograms? programsOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_GlassMode>()?.programs;

  @override
  State<GlassHost> createState() => _GlassHostState();
}

class _GlassHostState extends State<GlassHost> {
  late GlassEngine _engine;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  @override
  void didUpdateWidget(GlassHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.engine == oldWidget.engine) return;
    _engine.removeListener(_onEngineChanged);
    _listen();
  }

  void _listen() {
    _engine = (widget.engine ?? GlassEngine.instance)..addListener(_onEngineChanged);
    // After the first frame, so the shaders never delay the app's start.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted) _engine.start();
    });
  }

  void _onEngineChanged() => setState(() {});

  @override
  void dispose() {
    _engine.removeListener(_onEngineChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isSolid = widget.isTransparencyReduced || MediaQuery.highContrastOf(context);
    return _GlassMode(
      engine: _engine,
      programs: isSolid ? null : _engine.programs,
      child: GlassScope(child: widget.child),
    );
  }
}

class _GlassMode extends InheritedWidget {
  const _GlassMode({required this.engine, required this.programs, required super.child});

  final GlassEngine engine;
  final GlassPrograms? programs;

  @override
  bool updateShouldNotify(_GlassMode oldWidget) =>
      programs != oldWidget.programs || engine != oldWidget.engine;
}

/// A page whose glass pieces share one picture of what is behind them: everything in [child] except
/// the pieces of this scope. Put one around each screen that has glass of its own (the shell with its
/// tabs, Now playing). Pieces find the nearest scope above them.
///
/// Glass over glass: a scope inside another one is ordinary content of the outer one. A sheet on the
/// top navigator belongs to the [GlassHost]'s scope, so its picture shows the page with the page's
/// own glass and the scrim. A picture is taken only in frames where its content changed, and only
/// while a piece of its scope is on the screen.
class GlassScope extends StatefulWidget {
  const GlassScope({super.key, this.background, required this.child});

  /// What is under [child] where it is see-through. Null uses the page colour.
  final Color? background;
  final Widget child;

  static GlassScopePieces? maybePiecesOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ScopeLink>()?.pieces;

  @override
  State<GlassScope> createState() => _GlassScopeState();
}

class _GlassScopeState extends State<GlassScope> {
  final GlassScopePieces _pieces = GlassScopePieces();

  @override
  Widget build(BuildContext context) {
    final mode = context.dependOnInheritedWidgetOfExactType<_GlassMode>();
    return _ScopeLink(
      pieces: _pieces,
      child: _ScopeArea(
        pieces: _pieces,
        programs: mode?.programs,
        onFailed: mode?.engine.fail,
        background: widget.background ?? Theme.of(context).colorScheme.surface,
        pixelRatio: MediaQuery.devicePixelRatioOf(context),
        child: widget.child,
      ),
    );
  }
}

class _ScopeLink extends InheritedWidget {
  const _ScopeLink({required this.pieces, required super.child});

  final GlassScopePieces pieces;

  @override
  bool updateShouldNotify(_ScopeLink oldWidget) => pieces != oldWidget.pieces;
}

/// A glass piece as its scope sees it.
abstract interface class GlassPiece {
  /// The layer that draws the piece, or null while it is not painted.
  Layer? get pieceLayer;

  /// Whether the piece reads the picture where it is now.
  bool needsPicture(RenderBox scope);
}

/// What a scope and its pieces know of each other.
class GlassScopePieces {
  final Set<GlassPiece> _pieces = {};
  RenderGlassScope? _scope;

  void add(GlassPiece piece) => _pieces.add(piece);
  void remove(GlassPiece piece) => _pieces.remove(piece);

  RenderGlassScope? get scope => _scope;
  GlassPicture? get picture => _scope?._picture;

  /// True while the picture is being taken: the pieces and all that lies on them stay out of it.
  bool get areHidden => _areHidden;
  bool _areHidden = false;
}

class _ScopeArea extends SingleChildRenderObjectWidget {
  const _ScopeArea({
    required this.pieces,
    required this.programs,
    required this.onFailed,
    required this.background,
    required this.pixelRatio,
    required super.child,
  });

  final GlassScopePieces pieces;
  final GlassPrograms? programs;
  final void Function(Object error)? onFailed;
  final Color background;
  final double pixelRatio;

  @override
  RenderGlassScope createRenderObject(BuildContext context) => RenderGlassScope._(this);

  @override
  void updateRenderObject(BuildContext context, RenderGlassScope renderObject) =>
      renderObject._update(this);
}

class RenderGlassScope extends RenderProxyBox {
  RenderGlassScope._(this._config) {
    _config.pieces._scope = this;
  }

  _ScopeArea _config;
  GlassPicture? _picture;
  GlassContentRecord? _lastContent;
  ui.FragmentShader? _levelsShader;
  ui.Picture? _backgroundFill;

  /// How many pictures this scope has taken.
  @visibleForTesting
  int pictureCount = 0;

  @visibleForTesting
  GlassPicture? get picture => _picture;

  void _update(_ScopeArea config) {
    final isSame =
        config.programs == _config.programs &&
        config.background == _config.background &&
        config.pixelRatio == _config.pixelRatio;
    if (config.programs != _config.programs) {
      _levelsShader?.dispose();
      _levelsShader = null;
    }
    _config = config;
    if (isSame) return;
    _forget();
    markNeedsPaint();
  }

  void _forget() {
    _picture?.dispose();
    _backgroundFill?.dispose();
    _picture = null;
    _backgroundFill = null;
    _lastContent = null;
  }

  @override
  bool get isRepaintBoundary => true;

  @override
  OffsetLayer updateCompositedLayer({required covariant OffsetLayer? oldLayer}) =>
      oldLayer ?? _ScopeLayer(this);

  @override
  void performLayout() {
    final oldSize = hasSize ? size : null;
    super.performLayout();
    if (size != oldSize) _forget();
  }

  /// The layers of every piece on this page, or none when no piece needs the picture now.
  List<Layer> _piecesToHide(_ScopeLayer scopeLayer) {
    final layers = <Layer>[];
    var isPictureNeeded = false;
    for (final piece in _config.pieces._pieces) {
      final layer = piece.pieceLayer;
      if (layer == null || !_isInside(layer, scopeLayer)) continue;
      layers.add(layer);
      isPictureNeeded = isPictureNeeded || piece.needsPicture(this);
    }
    return isPictureNeeded ? layers : const [];
  }

  static bool _isInside(Layer layer, Layer scopeLayer) {
    Layer? up = layer;
    while (up != null && !identical(up, scopeLayer)) {
      up = up.parent;
    }
    return up != null;
  }

  /// Takes a new picture if the page behind the glass changed since the last one.
  void _updatePicture(_ScopeLayer layer, GlassPrograms programs) {
    final texels = GlassPicture.texelsFor(size, _config.pixelRatio * GlassCapture.scale);
    final content = GlassContentRecord()
      ..addPicture(Offset.zero, _backgroundFill ??= _fill(_config.background))
      ..pushTransform(GlassPicture.transformFor(size, texels).storage);
    _config.pieces._areHidden = true;
    try {
      layer.addChildrenToScene(content);
    } finally {
      _config.pieces._areHidden = false;
    }
    content.pop();
    final scene = content.build();
    try {
      if (_picture != null && content.drawsSameAs(_lastContent)) return;
      final shader = _levelsShader ??= programs.levels.fragmentShader();
      final taken = GlassPicture.take(scene, size, texels, shader);
      _picture?.dispose();
      _picture = taken;
      pictureCount++;
    } finally {
      _lastContent = content;
      scene.dispose();
    }
  }

  static ui.Picture _fill(Color color) {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawColor(color, BlendMode.src);
    return recorder.endRecording();
  }

  void _onFailed(Object error) {
    _forget();
    // Widgets can't be rebuilt while the scene is being built.
    final onFailed = _config.onFailed;
    SchedulerBinding.instance.addPostFrameCallback((_) => onFailed?.call(error));
  }

  @override
  void dispose() {
    _forget();
    _levelsShader?.dispose();
    if (_config.pieces._scope == this) _config.pieces._scope = null;
    super.dispose();
  }
}

/// Flutter adds this layer to the scene only in frames where something in it changed. Right then the
/// content is built once without the glass, for the picture, and then once more with it. Both happen
/// in one frame, so the glass is never a frame behind the page. Unchanged parts are handed to the
/// engine as they are, so the second time is cheap.
class _ScopeLayer extends OffsetLayer {
  _ScopeLayer(this._scope);

  final RenderGlassScope _scope;

  @override
  void addToScene(ui.SceneBuilder builder) {
    final programs = _scope._config.programs;
    final pieces = programs == null ? const <Layer>[] : _scope._piecesToHide(this);
    if (programs == null || pieces.isEmpty) {
      _scope._forget();
    } else {
      _markChanged(pieces);
      try {
        _scope._updatePicture(this, programs);
      } on Object catch (error) {
        _scope._onFailed(error);
      }
      _markChanged(pieces);
    }
    super.addToScene(builder);
  }

  /// The layers around a piece look different with and without it, so Flutter must not reuse them.
  void _markChanged(List<Layer> pieces) {
    for (final piece in pieces) {
      for (Layer? up = piece; up != null && !identical(up, this); up = up.parent) {
        if (!up.alwaysNeedsAddToScene) up.markNeedsAddToScene();
      }
    }
  }

  @override
  void detach() {
    super.detach();
    // The page is covered: its picture would only take memory.
    _scope._forget();
  }
}
