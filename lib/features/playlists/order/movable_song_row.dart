import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/selection/song_selection.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/oklch.dart';
import '../../../core/widgets/list_scrollbar.dart';
import '../../../data/logic/song_sort.dart';
import 'movable_songs.dart';
import 'playlist_order.dart';

/// How a song row looks and acts on a playlist's page. [moreBuilder] puts the drag handle over the
/// row's ⋮; while [isOrdering] a tap does nothing.
typedef MovableSongLook = ({bool isOrdering, Widget Function(Widget more) moreBuilder});

typedef MovableSongRowBuilder = Widget Function(SongEntry entry, MovableSongLook look);

/// Waits for [duration] with the finger within [_slop], then follows it.
class _HoldRecognizer extends LongPressGestureRecognizer {
  _HoldRecognizer({required Duration super.duration})
    : super(allowedButtonsFilter: (buttons) => buttons == kPrimaryButton);

  static const double _slop = 8;

  @override
  double get preAcceptSlopTolerance => _slop;
}

/// A song that can be held and dragged (design tonal-plmenu.js). Nothing in it changes its size
/// when the mode starts or ends.
class MovableSongRow extends ConsumerWidget {
  const MovableSongRow({
    super.key,
    required this.list,
    required this.playlistId,
    required this.entryId,
    required this.place,
    required this.songCount,
    required this.hasOrder,
    required this.title,
    required this.builder,
  });

  final MovableSongsState list;
  final int playlistId;
  final int entryId;
  final int place;
  final int songCount;

  /// With one song there is nothing to move: holding it selects.
  final bool hasOrder;
  final String title;
  final Widget Function(MovableSongLook look) builder;

  /// ⋮ turns into the handle, and back.
  static const Duration _swap = Duration(milliseconds: 180);

  Map<Type, GestureRecognizerFactory> _drag(Duration hold) => {
    _HoldRecognizer: GestureRecognizerFactoryWithHandlers<_HoldRecognizer>(
      () => _HoldRecognizer(duration: hold),
      (recognizer) => recognizer
        ..onLongPressStart = ((details) => list.hold(entryId, details.globalPosition.dy))
        ..onLongPressMoveUpdate = ((details) => list.dragTo(entryId, details.globalPosition.dy))
        ..onLongPressEnd = ((_) => list.drop(entryId))
        ..onLongPressCancel = (() => list.drop(entryId, isCancelled: true)),
    ),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isOn = ref.watch(playlistOrderProvider(playlistId).select((order) => order.isOn));
    final isSelecting = ref.watch(songSelectionProvider.select((state) => state.isActive));
    final canHold = !isSelecting && (isOn || hasOrder);
    return Semantics(
      value: isOn ? l10n.playlistsSongPlace(place + 1, songCount) : null,
      onLongPress: canHold && !isOn ? list.widget.onHold : null,
      onLongPressHint: canHold && !isOn ? l10n.playlistsMoveSongs : null,
      customSemanticsActions: isOn
          ? {
              if (place > 0)
                CustomSemanticsAction(label: l10n.playlistsOrderUp): () => list.moveBy(entryId, -1),
              if (place < songCount - 1)
                CustomSemanticsAction(label: l10n.playlistsOrderDown): () =>
                    list.moveBy(entryId, 1),
            }
          : null,
      child: RawGestureDetector(
        excludeFromSemantics: true,
        gestures: canHold ? _drag(AppMotion.selectionLongPress) : const {},
        child: ValueListenableBuilder(
          valueListenable: list.lifted,
          builder: (context, lifted, row) => Stack(
            children: [
              Positioned.fill(child: _LiftedCard(isShown: lifted == entryId)),
              row!,
            ],
          ),
          child: builder((
            isOrdering: isOn,
            moreBuilder: (more) => Stack(
              alignment: Alignment.center,
              children: [
                _Faded(isShown: !isOn, child: more),
                _Faded(
                  isShown: isOn,
                  child: RowDragHandle(
                    child: RawGestureDetector(
                      excludeFromSemantics: true,
                      behavior: HitTestBehavior.opaque,
                      gestures: isOn ? _drag(Duration.zero) : const {},
                      child: _Handle(
                        isOn: isOn,
                        lifted: list.lifted,
                        entryId: entryId,
                        onMove: (steps) => list.moveBy(entryId, steps),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          )),
        ),
      ),
    );
  }
}

/// Keeps its room and its state while it does not show; then it can't be used either.
class _Faded extends StatelessWidget {
  const _Faded({required this.isShown, required this.child});

  final bool isShown;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !isShown,
    child: ExcludeFocus(
      excluding: !isShown,
      child: ExcludeSemantics(
        excluding: !isShown,
        child: AnimatedOpacity(
          opacity: isShown ? 1 : 0,
          duration: MovableSongRow._swap,
          child: child,
        ),
      ),
    ),
  );
}

/// The card behind the song that is dragged.
class _LiftedCard extends StatelessWidget {
  const _LiftedCard({required this.isShown});

  final bool isShown;

  static const double _inset = 6;
  static const double _radius = 18;
  static const double _primaryShare = 0.14;
  static const Duration _fade = Duration(milliseconds: 160);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return IgnorePointer(
      child: AnimatedOpacity(
        opacity: isShown ? 1 : 0,
        duration: AppMotion.isReduced(context) ? Duration.zero : _fade,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: _inset),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: mixOklch(colors.primary, colors.surfaceContainer, _primaryShare),
              borderRadius: BorderRadius.circular(_radius),
              boxShadow: context.appColors.shadows,
            ),
          ),
        ),
      ),
    );
  }
}

class _MoveIntent extends Intent {
  const _MoveIntent(this.steps);
  final int steps;
}

/// The drag handle. With a keyboard, Up and Down move the song. A screen reader has "Move up" and
/// "Move down" on the row instead.
class _Handle extends StatefulWidget {
  const _Handle({
    required this.isOn,
    required this.lifted,
    required this.entryId,
    required this.onMove,
  });

  final bool isOn;
  final ValueNotifier<int?> lifted;
  final int entryId;
  final ValueChanged<int> onMove;

  @override
  State<_Handle> createState() => _HandleState();
}

class _HandleState extends State<_Handle> {
  bool _showsFocus = false;

  static const double _focusWidth = 3;
  static const double _focusRadius = 14;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return FocusableActionDetector(
      enabled: widget.isOn,
      includeFocusSemantics: false,
      onShowFocusHighlight: (shows) => setState(() => _showsFocus = shows),
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.arrowUp): _MoveIntent(-1),
        SingleActivator(LogicalKeyboardKey.arrowDown): _MoveIntent(1),
      },
      actions: {
        _MoveIntent: CallbackAction<_MoveIntent>(onInvoke: (intent) => widget.onMove(intent.steps)),
      },
      child: Container(
        width: AppSizes.iconButton,
        height: AppSizes.iconButton,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(_focusRadius),
          border: _showsFocus ? Border.all(color: colors.primary, width: _focusWidth) : null,
        ),
        child: ExcludeSemantics(
          child: ValueListenableBuilder(
            valueListenable: widget.lifted,
            builder: (context, lifted, _) => Icon(
              AppIcons.dragIndicator,
              color: lifted == widget.entryId ? colors.primary : colors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
