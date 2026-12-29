import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../format/artist_name.dart';
import '../format/duration_format.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_dimensions.dart';
import '../selection/selectable_song_list.dart';
import '../selection/song_selection.dart';
import '../theme/app_icons.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';
import 'double_tap_guard.dart';
import 'keeps_its_room.dart';
import 'playing_indicator.dart';
import 'list_scrollbar.dart';
import 'pressable.dart';
import 'row_highlight.dart';
import 'song_cover.dart';

/// A song in a list (spec §2 "Song row"): cover 52, title (2 lines), artist, duration, and a
/// separate ⋮ button. The song that plays shows its title in `primary` and the playing bars
/// instead of the duration.
///
/// With a [songId] inside a [SelectableSongList], a long-press (~450 ms without moving) starts
/// selection mode (design tonal-select.js); while selecting, a tap ticks the row, the cover
/// shows a tick, the row is tinted and the ⋮ button hides.
class SongRow extends StatelessWidget {
  const SongRow({
    super.key,
    required this.title,
    required this.artist,
    required this.duration,
    required this.cover,
    this.artwork,
    this.isNowPlaying = false,
    this.isPlaying = false,
    this.onTap,
    this.onMore,
    this.songId,
    this.startsSelection = true,
    this.moreBuilder,
  });

  final String title;

  /// Null or empty shows "Unknown artist".
  final String? artist;
  final Duration duration;
  final CoverArt cover;

  /// Where [cover]'s picture comes from when it loads on its own. Only the cover is built again when
  /// it arrives, not the whole row.
  final ProviderListenable<AsyncValue<Uint8List?>>? artwork;

  /// This row's song is the current song.
  final bool isNowPlaying;

  /// The current song is playing (not paused): the bars move.
  final bool isPlaying;
  final VoidCallback? onTap;

  /// Opens the song menu. Null hides the ⋮ button.
  final VoidCallback? onMore;

  /// The song's id: makes the row selectable inside a [SelectableSongList].
  final int? songId;

  /// False where holding the row does something else (a playlist's songs are dragged). While
  /// selecting, holding it ticks it all the same.
  final bool startsSelection;

  /// Gets the ⋮ button and may put something in its place, of the same size.
  final Widget Function(Widget more)? moreBuilder;

  static const double _gap = 14;
  static const double _padding = AppSpacing.sm;
  static const double _lineGap = 1;

  /// The height of a row whose title has one line, at the user's text size. No row is less high.
  static double leastHeightOf(BuildContext context) {
    final text = context.appText;
    final words =
        _lineHeightOf(context, text.rowTitle) + _lineGap + _lineHeightOf(context, text.rowSubtitle);
    return math.max(AppSizes.songRowMinHeight, math.max(AppSizes.rowCover, words) + 2 * _padding);
  }

  static double _lineHeightOf(BuildContext context, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(style: DefaultTextStyle.of(context).style.merge(style)),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    final height = painter.preferredLineHeight;
    painter.dispose();
    return height;
  }

  @override
  Widget build(BuildContext context) {
    final id = songId;
    final place = id == null ? null : SelectableSongList.placeOf(context);
    if (id == null || place == null) return _buildRow(context);
    return _SelectableSongRow(songId: id, place: place, row: this);
  }

  static Widget _plainMore(Widget more) => more;

  /// [selection] is null outside selection mode, else whether this row is ticked.
  Widget _buildRow(BuildContext context, {bool? selection, VoidCallback? onSelectTap}) {
    final isSelecting = selection != null;
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final text = context.appText;
    final artistName = shownArtist(artist, l10n.unknownArtist);

    final titleStyle = isNowPlaying && selection != true
        ? text.rowTitle.copyWith(color: colors.primary, fontWeight: AppFontWeights.semiBoldPlus)
        : text.rowTitle.copyWith(color: colors.onSurface);

    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.songRowMinHeight),
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          start: AppSpacing.listSide,
          // Design `.row-wrap > .row { padding-right: 4px }` before the ⋮ button.
          end: onMore == null ? AppSpacing.listSide : AppSpacing.xs,
          top: _padding,
          bottom: _padding,
        ),
        child: Row(
          children: [
            _CoverWithTick(
              cover: _RowCover(art: cover, artwork: artwork),
              selection: selection,
            ),
            const SizedBox(width: _gap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: titleStyle),
                  const SizedBox(height: _lineGap),
                  Text(
                    artistName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.rowSubtitle.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(width: _gap),
            if (isNowPlaying)
              Semantics(
                label: l10n.songNowPlaying,
                child: PlayingIndicator(color: colors.primary, isAnimating: isPlaying),
              )
            else
              Text(
                formatSongDuration(duration),
                style: text.rowTrailing.copyWith(color: colors.onSurfaceVariant),
              ),
          ],
        ),
      ),
    );

    // The ⋮ lies inside the pressed area, so the highlight covers the whole width.
    Widget pressable(Widget child) => Pressable(
      onTap: isSelecting ? onSelectTap : onTap,
      pressedScale: 1,
      // While selecting it is a tick box.
      isButton: !isSelecting && onTap != null,
      overlayColor: rowHighlightOf(context),
      child: child,
    );
    if (onMore == null) return pressable(content);
    return RowWithMore(
      builder: (context, moreStates) => pressable(
        Row(
          children: [
            Expanded(child: content),
            // Hidden but still taking its room while selecting, so rows don't shift.
            KeepsItsRoom(
              isVisible: !isSelecting,
              child: (moreBuilder ?? _plainMore)(
                RowMoreButton(
                  states: moreStates,
                  onPressed: onMore,
                  tooltip: l10n.songMoreFor(title),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
        ),
      ),
    );
  }
}

/// A [SongRow] that can be picked in selection mode. Registers itself with [SongRowLocator]
/// while built, so a delete can tell whether it is on screen.
class _SelectableSongRow extends ConsumerStatefulWidget {
  const _SelectableSongRow({required this.songId, required this.place, required this.row});

  final int songId;
  final SongListPlace place;
  final SongRow row;

  @override
  ConsumerState<_SelectableSongRow> createState() => _SelectableSongRowState();
}

class _SelectableSongRowState extends ConsumerState<_SelectableSongRow> {
  late final SongRowLocator _locator = ref.read(songRowLocatorProvider);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _locator.register(widget.place.listKey, widget.songId, context);
  }

  @override
  void didUpdateWidget(_SelectableSongRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.songId != widget.songId || oldWidget.place.listKey != widget.place.listKey) {
      _locator.unregister(oldWidget.place.listKey, oldWidget.songId, context);
      _locator.register(widget.place.listKey, widget.songId, context);
    }
  }

  @override
  void dispose() {
    _locator.unregister(widget.place.listKey, widget.songId, context);
    super.dispose();
  }

  void _onLongPress() {
    final place = widget.place;
    ref.read(songSelectionProvider.notifier).longPress(place.listKey, place.songIds, widget.songId);
  }

  @override
  Widget build(BuildContext context) {
    final listKey = widget.place.listKey;
    final songId = widget.songId;
    final selection = ref.watch(
      songSelectionProvider.select(
        (state) => state.isActive && state.listKey == listKey ? state.isSelected(songId) : null,
      ),
    );
    final colors = context.colors;
    final row = widget.row._buildRow(
      context,
      selection: selection,
      onSelectTap: () {
        ref.read(songSelectionProvider.notifier).toggle(songId);
        // Unticking the last song ended the selecting: another tap would play this one.
        if (!ref.read(songSelectionProvider).isActive) DoubleTapGuard.ignoreSecondTap(context);
      },
    );
    return Semantics(
      enabled: selection == null ? null : true,
      checked: selection,
      child: RawGestureDetector(
        gestures: {
          if (widget.row.startsSelection || selection != null)
            LongPressGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
                  () => LongPressGestureRecognizer(duration: AppMotion.selectionLongPress),
                  (recognizer) => recognizer.onLongPress = _onLongPress,
                ),
        },
        child: AnimatedContainer(
          duration: AppMotion.isReduced(context) ? Duration.zero : AppMotion.selectionTint,
          color: selection == true
              ? colors.primary.withValues(alpha: _selectedTintAlpha)
              : colors.primary.withValues(alpha: 0),
          child: row,
        ),
      ),
    );
  }

  // Design: the ticked row's background is primary at 14%, the whole width.
  static const double _selectedTintAlpha = 0.14;
}

/// The row's cover, which waits for its picture by itself. A row that rushes by under the scrollbar
/// does not ask for it: the rows where the finger stops would wait behind hundreds of others.
class _RowCover extends ConsumerStatefulWidget {
  const _RowCover({required this.art, required this.artwork});

  final CoverArt art;
  final ProviderListenable<AsyncValue<Uint8List?>>? artwork;

  @override
  ConsumerState<_RowCover> createState() => _RowCoverState();
}

class _RowCoverState extends ConsumerState<_RowCover> {
  bool _hasAsked = false;

  @override
  Widget build(BuildContext context) {
    final art = widget.art;
    final artwork = widget.artwork;
    _hasAsked = _hasAsked || !ListScrollbar.isRushing(context);
    return SongCover(
      art: artwork == null || !_hasAsked
          ? art
          : CoverArt(
              seedKey: art.seedKey,
              title: art.title,
              artworkBytes: ref.watch(artwork).value,
            ),
      size: AppSizes.rowCover,
      radius: AppRadii.cover,
    );
  }
}

/// The cover, with selection mode's tick: an empty ring in the corner while selecting, filling
/// the whole cover with a check when ticked (design `.sel-tick`).
class _CoverWithTick extends StatelessWidget {
  const _CoverWithTick({required this.cover, required this.selection});

  final Widget cover;
  final bool? selection;

  static const double _ringSize = 20;
  static const double _ringInset = 3;
  static const double _ringWidth = 2;

  @override
  Widget build(BuildContext context) {
    final isTicked = selection ?? false;
    if (selection == null) return cover;
    final colors = context.colors;
    final duration = AppMotion.isReduced(context)
        ? Duration.zero
        : AppMotion.standard.settleDuration;
    return SizedBox.square(
      dimension: AppSizes.rowCover,
      child: Stack(
        children: [
          cover,
          AnimatedPositioned(
            duration: duration,
            curve: AppMotion.standard.curve,
            right: isTicked ? 0 : _ringInset,
            bottom: isTicked ? 0 : _ringInset,
            width: isTicked ? AppSizes.rowCover : _ringSize,
            height: isTicked ? AppSizes.rowCover : _ringSize,
            child: AnimatedContainer(
              duration: duration,
              decoration: BoxDecoration(
                color: isTicked ? colors.primary : colors.surface,
                borderRadius: isTicked
                    ? BorderRadius.circular(AppRadii.cover)
                    : BorderRadius.circular(_ringSize / 2),
                border: isTicked
                    ? null
                    : Border.all(color: colors.onSurfaceVariant, width: _ringWidth),
              ),
              child: isTicked ? Icon(AppIcons.check, color: colors.onPrimary) : null,
            ),
          ),
        ],
      ),
    );
  }
}
