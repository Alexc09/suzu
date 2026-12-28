import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock.dart';
import '../../core/glass/glass.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_status_bar.dart';
import '../../core/theme/dark_theme_of.dart';
import '../../core/theme/oklch.dart';
import '../../core/widgets/save_or_tell.dart';
import '../../data/settings/desk_settings_store.dart';
import '../../platform/providers.dart';
import '../../platform/screen_awake_holds.dart';
import '../../platform/system_bars_service.dart';
import 'desk_actions.dart';
import 'desk_buttons.dart';
import 'desk_night.dart';
import 'desk_scene.dart';
import 'desk_scenes.dart';
import 'desk_scenes_sheet.dart';
import 'desk_settings.dart';
import 'desk_stage.dart';
import 'desk_view_model.dart';

/// Opens "Suzu on your desk" over the whole app.
Future<void> openDeskPage(BuildContext context, {List<DeskScene> scenes = deskScenes}) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final container = ProviderScope.containerOf(context, listen: false);
  // First, or the page would open with another scene and flash the hint.
  final settings = await container.read(deskSettingsProvider.future);
  if (!navigator.mounted) return;
  final fade = AppMotion.isReduced(navigator.context) ? Duration.zero : DeskPage.openFade;
  await navigator.push(
    // Not a MaterialPageRoute: on an iPhone its swipe from the edge would go back where a swipe
    // changes the scene.
    PageRouteBuilder<void>(
      transitionDuration: fade,
      reverseTransitionDuration: fade,
      pageBuilder: (_, _, _) => DeskPage(scenes: scenes, hasHint: !settings.isHintSeen),
      transitionsBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
    ),
  );
}

/// The playing song as a record player, a calm clock and other scenes, for a phone on a stand. It
/// keeps the screen on and hides the phone's own bars while it is open.
class DeskPage extends ConsumerStatefulWidget {
  const DeskPage({super.key, this.scenes = deskScenes, this.hasHint = false});

  static const Duration openFade = Duration(milliseconds: 280);

  /// At least one.
  final List<DeskScene> scenes;

  /// "Swipe sideways for another scene", until the scene changes.
  final bool hasHint;

  @override
  ConsumerState<DeskPage> createState() => _DeskPageState();
}

class _DeskPageState extends ConsumerState<DeskPage> {
  static const Duration _buttonsStay = Duration(seconds: 5);
  static const Duration _buttonsStayAtNight = Duration(seconds: 3);
  static const Duration _buttonsFade = Duration(milliseconds: 300);

  /// A drag is a swipe when it is longer than this, and this much longer sideways than up or down.
  static const double _swipeDistance = 60;
  static const double _swipeSlant = 1.4;

  static final Color _text = oklch(0.94, 0.01, 80);

  // Read early: `ref` can't be used in dispose.
  late final ScreenAwakeHolds _screenAwake = ref.read(screenAwakeHoldsProvider);
  late final SystemBarsService _bars = ref.read(systemBarsServiceProvider);
  late final AppLifecycleListener _lifecycle;

  late final ValueNotifier<DateTime> _clock = ValueNotifier(_thisMinute());
  late DeskNight _night = DeskNight(isAutomaticallyOn: _isAutomaticallyNight());
  late bool _hasHint = widget.hasHint;
  bool _areButtonsShown = true;
  bool _areBarsHidden = false;

  /// Only another scene comes in with a movement, not the first one.
  bool _hasChangedScene = false;

  /// Set when the page begins to close.
  bool _isLeaving = false;

  /// Neither a sheet nor a page lies above.
  bool _isOnTop = true;

  /// False under another full page.
  bool _isVisible = true;

  /// It keeps the buttons: nobody finds what comes and goes.
  bool _hasScreenReader = false;
  Offset? _dragStart;
  Timer? _buttonsTimer;
  Timer? _minuteTimer;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: (_) => _onAppMoved());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final couldHideButtons = _canHideButtons;
    _isVisible = TickerMode.valuesOf(context).enabled;
    _isOnTop = _isVisible && (ModalRoute.isCurrentOf(context) ?? true);
    _hasScreenReader = MediaQuery.accessibleNavigationOf(context);
    _holdScreen();
    _followClock();
    // This also runs for a change of the theme, as with each song: only what concerns the buttons
    // brings them back.
    if (_buttonsTimer == null || _canHideButtons != couldHideButtons) _keepButtons();
  }

  @override
  void dispose() {
    _buttonsTimer?.cancel();
    _minuteTimer?.cancel();
    _lifecycle.dispose();
    // Only now, when the page below is back: the chords there may need the screen on too.
    _screenAwake.set(this, keepsOn: false);
    _setBarsHidden(false);
    _clock.dispose();
    super.dispose();
  }

  // ---- the phone around the page ----

  void _holdScreen() {
    _screenAwake.set(this, keepsOn: _isVisible);
    _setBarsHidden(_isVisible && !_isLeaving);
  }

  void _setBarsHidden(bool areHidden) {
    if (areHidden == _areBarsHidden) return;
    _areBarsHidden = areHidden;
    // Not worth a message: the page works with the bars too.
    (areHidden ? _bars.hide() : _bars.show()).catchError(
      (Object error) => debugPrint('The system bars: $error'),
    );
  }

  bool get _isAppInFront => SchedulerBinding.instance.framesEnabled;

  void _onAppMoved() {
    _followClock();
    setState(() {});
  }

  // ---- time ----

  DateTime _thisMinute() {
    final now = ref.read(clockProvider).now();
    return DateTime(now.year, now.month, now.day, now.hour, now.minute);
  }

  /// Shows the time now, and again at every full minute while the page can be seen.
  void _followClock() {
    _minuteTimer?.cancel();
    _minuteTimer = null;
    if (!_isVisible || !_isAppInFront) return;
    _clock.value = _thisMinute();
    _followNight();
    final now = ref.read(clockProvider).now();
    final sinceMinute = Duration(
      seconds: now.second,
      milliseconds: now.millisecond,
      microseconds: now.microsecond,
    );
    _minuteTimer = Timer(const Duration(minutes: 1) - sinceMinute, () => setState(_followClock));
  }

  DeskSettings get _settings => ref.read(deskSettingsProvider).value ?? const DeskSettings();

  bool _isAutomaticallyNight() => _settings.dimsAtNight && isDeskDimHour(_clock.value);

  void _followNight() => _night = _night.follow(isAutomaticallyOn: _isAutomaticallyNight());

  // ---- buttons ----

  bool get _canHideButtons => _isOnTop && !_hasScreenReader;

  /// Shows the buttons, and hides them once nothing was pressed for a while.
  void _keepButtons() {
    _areButtonsShown = true;
    _buttonsTimer?.cancel();
    if (!_canHideButtons) return;
    _buttonsTimer = Timer(_night.isNight ? _buttonsStayAtNight : _buttonsStay, _hideButtons);
  }

  void _showButtons() => setState(_keepButtons);

  void _hideButtons() {
    _buttonsTimer?.cancel();
    if (_hasScreenReader) return;
    setState(() => _areButtonsShown = false);
  }

  VoidCallback _pressed(VoidCallback action) => () {
    action();
    _showButtons();
  };

  void _toggleNight() => _night = _night.toggled();

  void _close() => Navigator.of(context).maybePop();

  // ---- scenes ----

  /// The first scene also when the saved one is not known.
  int _sceneIndex(String? sceneId) {
    final index = widget.scenes.indexWhere((scene) => scene.id == sceneId);
    return index < 0 ? 0 : index;
  }

  DeskScene get _scene => widget.scenes[_sceneIndex(_settings.sceneId)];

  void _moveScene(int step) {
    final scene = widget.scenes[(_sceneIndex(_settings.sceneId) + step) % widget.scenes.length];
    _prepareScene(scene);
    ref.read(deskSettingsProvider.notifier).moveToScene(scene.id);
    _showButtons();
  }

  void _prepareScene(DeskScene next) {
    if (next.id == _scene.id) return;
    // Not when it first shows: Android's own box about full screens can cover it then.
    if (_hasHint) ref.read(deskSettingsProvider.notifier).markHintSeen();
    _hasHint = false;
    _hasChangedScene = true;
  }

  Future<void> _pickScene() async {
    final scene = await showDeskScenesSheet(context, scenes: widget.scenes, current: _scene);
    if (scene == null || !mounted) return;
    _prepareScene(scene);
    await saveOrTell(context, () async {
      await ref.read(deskSettingsProvider.notifier).chooseScene(scene.id);
      return true;
    });
    if (mounted) _showButtons();
  }

  void _endSwipe(DragEndDetails drag) {
    final start = _dragStart;
    if (start == null) return;
    final moved = drag.globalPosition - start;
    final isSwipe =
        moved.dx.abs() > _swipeDistance && moved.dx.abs() > _swipeSlant * moved.dy.abs();
    if (isSwipe) _moveScene(moved.dx < 0 ? 1 : -1);
  }

  /// Only what no part with the keyboard focus took: Space presses that part, and the arrows move a
  /// line through the song.
  KeyEventResult _onKey(FocusNode page, KeyEvent event) {
    final action = _actionOf(event.logicalKey, isPartFocused: !page.hasPrimaryFocus);
    if (event is KeyDownEvent) (action ?? _showButtons)();
    return action == null ? KeyEventResult.ignored : KeyEventResult.handled;
  }

  /// Null when the key is not the page's. A media key that is not needed goes on to the phone.
  VoidCallback? _actionOf(LogicalKeyboardKey key, {required bool isPartFocused}) {
    final playPause = ref.read(deskPlayerProvider).playPause;
    final isPlaying = ref.read(deskIsPlayingProvider);
    return switch (key) {
      LogicalKeyboardKey.arrowRight => () => _moveScene(1),
      LogicalKeyboardKey.arrowLeft => () => _moveScene(-1),
      LogicalKeyboardKey.escape => _close,
      _ when isPartFocused => null,
      LogicalKeyboardKey.space || LogicalKeyboardKey.mediaPlayPause => playPause,
      LogicalKeyboardKey.mediaPlay when !isPlaying => playPause,
      LogicalKeyboardKey.mediaPause when isPlaying => playPause,
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    ref.listen(deskSettingsProvider, (_, _) => setState(_followNight));
    final sceneId = ref.watch(deskSettingsProvider.select((settings) => settings.value?.sceneId));
    final sceneIndex = _sceneIndex(sceneId);
    final scene = widget.scenes[sceneIndex];
    final song = ref.watch(deskSongProvider);
    final isPlaying = ref.watch(deskIsPlayingProvider);
    final player = ref.watch(deskPlayerProvider);
    final place = ref.watch(deskSongPlaceProvider);
    final isReduced = AppMotion.isReduced(context);
    final screen = MediaQuery.sizeOf(context);
    final data = DeskSceneData(
      title: song.title,
      artist: song.artist,
      coverBytes: song.coverBytes,
      hue: ref.watch(deskCoverHueProvider) ?? tonalDefaultHue,
      progress: place.progress,
      clock: _clock,
      isPlaying: isPlaying,
      isNight: _night.isNight,
      isMoving: isPlaying && _isOnTop && _isAppInFront && !isReduced,
      isUpright: screen.height > screen.width,
      levels: ref.watch(soundLevelsServiceProvider).levels,
      actions: DeskActions(
        playPause: player.playPause,
        next: player.next,
        previous: player.previous,
        close: _close,
        openScenes: _pickScene,
        jumpTo: place.jumpTo,
        beginDrag: place.beginDrag,
        moveDrag: place.moveDrag,
        endDrag: place.endDrag,
        cancelDrag: place.cancelDrag,
      ),
    );
    final stage = _SceneEntrance(
      key: ValueKey(scene.id),
      isAnimated: _hasChangedScene && !isReduced,
      child: DeskStage(
        scene: scene,
        data: data,
        drift: isReduced ? Offset.zero : deskDriftAt(_clock.value),
      ),
    );
    final buttons = DeskButtons(
      isShown: _areButtonsShown,
      isUnderSheet: !_isOnTop,
      fade: isReduced ? Duration.zero : _buttonsFade,
      sceneName: scene.name(l10n),
      sceneIndex: sceneIndex,
      sceneCount: widget.scenes.length,
      isNight: data.isNight,
      isPlaying: isPlaying,
      isUpright: data.isUpright,
      hasHint: _hasHint,
      hasControls: !scene.hasOwnControls,
      commands: DeskCommands(
        close: _close,
        toggleNight: _pressed(_toggleNight),
        openScenes: _pickScene,
        playPause: _pressed(player.playPause),
        next: _pressed(player.next),
        previous: _pressed(player.previous),
        stay: _showButtons,
      ),
    );
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) return;
        _isLeaving = true;
        _holdScreen();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: statusBarStyleOver(Brightness.dark),
        child: Semantics(
          scopesRoute: true,
          namesRoute: true,
          explicitChildNodes: true,
          label: l10n.deskTitle,
          child: Theme(
            data: darkThemeOf(context),
            child: FocusScope(
              autofocus: true,
              onKeyEvent: _onKey,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onTap: () => _areButtonsShown ? _hideButtons() : _showButtons(),
                onPanDown: (drag) => _dragStart = drag.globalPosition,
                onPanEnd: _endSwipe,
                child: GlassScope(
                  background: Colors.black,
                  // A Scaffold for the message that a choice could not be saved.
                  child: Scaffold(
                    backgroundColor: Colors.black,
                    body: Material(
                      type: MaterialType.transparency,
                      textStyle: TextStyle(color: _text),
                      child: Stack(fit: StackFit.expand, children: [stage, buttons]),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A new scene comes in out of the dark, a little too large at first.
class _SceneEntrance extends StatefulWidget {
  const _SceneEntrance({super.key, required this.isAnimated, required this.child});

  final bool isAnimated;
  final Widget child;

  @override
  State<_SceneEntrance> createState() => _SceneEntranceState();
}

class _SceneEntranceState extends State<_SceneEntrance> with SingleTickerProviderStateMixin {
  static const Duration _length = Duration(milliseconds: 420);
  static const double _firstScale = 1.03;

  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: _length,
    value: widget.isAnimated ? 0 : 1,
  );
  late final Animation<double> _shown = CurvedAnimation(parent: _entrance, curve: Curves.easeOut);

  @override
  void initState() {
    super.initState();
    if (widget.isAnimated) _entrance.forward();
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _shown,
    child: ScaleTransition(
      scale: Tween<double>(begin: _firstScale, end: 1).animate(_shown),
      child: widget.child,
    ),
  );
}
