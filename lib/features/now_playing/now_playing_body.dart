import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/settings/ai_enabled.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/widgets/ai_tag_chip.dart';
import '../../core/widgets/even_button_row.dart';
import '../../core/widgets/min_touch_target.dart';
import '../../core/widgets/pill_button.dart';
import '../../platform/models.dart';
import '../../shared/notes/song_note_flow.dart';
import 'clearer_borders.dart';
import 'cover_fit_layout.dart';
import 'cover_swap.dart';
import 'chords/chord_progression_line.dart';
import 'chords/chords_frame.dart';
import 'chords/chords_landscape_layout.dart';
import 'chords/chords_pane.dart';
import 'chords/chords_tool_chips.dart';
import 'lyrics/lyrics_pane.dart';
import 'lyrics/lyrics_tool_chips.dart';
import 'more_like_this_sheet.dart';
import 'now_playing_controls.dart';
import 'now_playing_cover.dart';
import 'now_playing_gaps.dart';
import 'now_playing_head.dart';
import 'now_playing_mode.dart';
import 'now_playing_quick_actions.dart';
import 'now_playing_tag_row.dart';
import 'now_playing_title.dart';
import 'opening/opening_part.dart';
import 'pane_mode_layout.dart';
import 'shown_song.dart';
import 'snack_bar_place.dart';
import 'song_info_sheet.dart';
import 'song_tags_wording.dart';

/// Now playing's parts in one column, or two in landscape: with the big cover, the
/// lyrics or the chords.
class NowPlayingBody extends ConsumerStatefulWidget {
  const NowPlayingBody({
    super.key,
    required this.songId,
    required this.mode,
    required this.onToggle,
    required this.onCoverRect,
    required this.onPaneRect,
  });

  final int songId;
  final NowPlayingMode mode;

  /// The button of a view was pressed.
  final ValueChanged<NowPlayingMode> onToggle;
  final ValueChanged<Rect> onCoverRect;
  final ValueChanged<Rect> onPaneRect;

  @override
  ConsumerState<NowPlayingBody> createState() => _NowPlayingBodyState();
}

class _NowPlayingBodyState extends ConsumerState<NowPlayingBody> with TickerProviderStateMixin {
  /// Below this the cover stops shrinking and the page scrolls instead (very small screens, big
  /// font sizes).
  static const double _coverMinSize = 160;

  /// Upright, lower than this: the two buttons stay side by side and long words wrap, so the quick
  /// actions are on the screen.
  static const double _lowPortraitHeight = 700;

  /// Above this text size the page scrolls on a low screen anyway, and the buttons get their room.
  static const double _mostTextOnOneScreen = 1.3;

  /// Landscape: the share of the width for the head, cover and quick actions.
  static const double _landscapeLeftShare = 0.4;

  /// Landscape: the cover's smallest side before the page scrolls.
  static const double _landscapeCoverMinSize = 120;

  /// Landscape, lower than this: the tags and buttons stay on one line that scrolls sideways, so the
  /// player's controls are all on the screen.
  static const double _lowLandscapeHeight = 350;

  late final CoverSwap _swap = CoverSwap(this);

  @override
  void didUpdateWidget(NowPlayingBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mode == widget.mode) return;
    _swap.start(
      context,
      isOnlyPane: oldWidget.mode != NowPlayingMode.cover && widget.mode != NowPlayingMode.cover,
    );
  }

  @override
  void dispose() {
    _swap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final quickActions = _part(
      OpeningPart.quickActions,
      NowPlayingQuickActions(songId: widget.songId, mode: widget.mode, onToggle: widget.onToggle),
    );
    final songId = widget.songId;
    final (Widget, Widget)? view = switch (widget.mode) {
      NowPlayingMode.cover => null,
      NowPlayingMode.lyrics => (LyricsToolChips(songId: songId), LyricsPane(songId: songId)),
      NowPlayingMode.chords => (ChordsToolChips(songId: songId), ChordsPane(songId: songId)),
    };
    if (view case (final tools, final pane)) {
      if (widget.mode == NowPlayingMode.chords && ChordsRoom.isLandscape(context)) {
        return MinTouchTargetArea(
          child: ChordsLandscapeLayout(
            songId: songId,
            swap: _swap,
            tools: ChordsToolChips(songId: songId, isOneLine: true),
            pane: pane,
            menuButton: _menuButton,
            titleRow: _part(
              OpeningPart.title,
              NowPlayingTitle(songId: songId, isCompact: true, isOneLine: true),
            ),
            seekBar: _part(
              OpeningPart.seekBar,
              NowPlayingSeekBar(
                gapAbove: NowPlayingGaps.lyricsSeek,
                betweenTimes: ChordProgressionLine(songId: songId),
              ),
            ),
            controls: const OpeningPart(
              index: OpeningPart.controls,
              fades: false,
              child: NowPlayingControls(size: NowPlayingControlsSize.slim),
            ),
            onPaneRect: widget.onPaneRect,
          ),
        );
      }
      return MinTouchTargetArea(
        child: PaneModeLayout(
          songId: songId,
          swap: _swap,
          tools: tools,
          pane: pane,
          head: _head(),
          titleRow: _part(
            OpeningPart.title,
            NowPlayingTitle(songId: widget.songId, isCompact: true),
          ),
          seekBar: _part(
            OpeningPart.seekBar,
            NowPlayingSeekBar(
              gapAbove: NowPlayingGaps.lyricsSeek,
              betweenTimes: widget.mode == NowPlayingMode.chords
                  ? ChordProgressionLine(songId: songId)
                  : null,
            ),
          ),
          controls: _controls,
          quickActions: quickActions,
          landscapeLeftShare: _landscapeLeftShare,
          onPaneRect: widget.onPaneRect,
        ),
      );
    }
    return _coverMode(context, quickActions);
  }

  /// Comes in with the opening page, and late when the cover and the lyrics change places.
  Widget _part(int index, Widget child) => OpeningPart(index: index, child: _swap.late(child));

  /// Glass only moves.
  static const Widget _controls = OpeningPart(
    index: OpeningPart.controls,
    fades: false,
    child: NowPlayingControls(),
  );

  NowPlayingMenuButton get _menuButton =>
      NowPlayingMenuButton(songId: widget.songId, mode: widget.mode, onToggle: widget.onToggle);

  Widget _head() => OpeningPart(
    index: OpeningPart.head,
    child: NowPlayingHead(menuButton: _menuButton),
  );

  Widget _cover() => _swap.cover(
    RectReporter(
      onRect: (rect) {
        _swap.coverRect = rect;
        widget.onCoverRect(rect);
      },
      child: NowPlayingBigCover(songId: widget.songId),
    ),
  );

  Widget _coverMode(BuildContext context, Widget quickActions) {
    final l10n = AppLocalizations.of(context);
    final songId = widget.songId;
    final tags = ref.watch(shownDetailsProvider.select((details) => details?.tags));
    final isAiOn = ref.watch(aiEnabledProvider);
    final tagChip = isAiOn && tags != null
        ? ClearerBorders(
            child: AiTagChip(
              confidence: tags.chipConfidence,
              styleNames: tags.styleNames,
              isMix: tags.isMix,
              onTap: () => showSongInfoSheet(this.context, songId),
            ),
          )
        : null;
    final tagRow = _tagRow(tagChip);
    final pills = [
      if (isAiOn && tags != null)
        PillButton(
          label: l10n.nowPlayingMoreLikeThis,
          icon: AppIcons.autoAwesome,
          style: PillButtonStyle.tonal,
          onPressed: () => showMoreLikeThisSheet(this.context, songId),
        ),
      if (!isOpenedFile(songId))
        ClearerBorders(
          child: PillButton(
            label: l10n.nowPlayingSongInfo,
            icon: AppIcons.info,
            style: PillButtonStyle.outline,
            onPressed: () => showSongInfoSheet(this.context, songId),
          ),
        ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final isLandscape = constraints.maxWidth > constraints.maxHeight;
        return SingleChildScrollView(
          // Always scrollable so a drag down at the top reaches the page's close gesture.
          physics: const AlwaysScrollableScrollPhysics(parent: ClampingScrollPhysics()),
          child: MinTouchTargetArea(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isLandscape ? AppSpacing.xl : NowPlayingGaps.pageSide,
              ),
              child: isLandscape
                  ? _landscape(constraints, quickActions, tagRow, pills)
                  : _portrait(constraints, quickActions, tagRow, pills),
            ),
          ),
        );
      },
    );
  }

  /// [chip] and the note on the song, or null when the song has neither.
  Widget? _tagRow(Widget? chip) {
    final (:song, :note, :isLoading) = ref.watch(shownNoteProvider);
    if (chip == null && note == null && !isLoading) return null;
    return NowPlayingTagRow(
      chip: chip,
      note: song != null && note != null
          ? NowPlayingNote(
              note: note,
              onTap: () => openSongNote(context, song: song, note: note),
            )
          : chip == null
          ? const NowPlayingNote.room()
          : null,
    );
  }

  /// One column: head, cover, then title, tags, seek bar, controls, pills and quick actions, with
  /// the design's gaps (`.np-*`, `.seek`).
  Widget _portrait(
    BoxConstraints constraints,
    Widget quickActions,
    Widget? tagRow,
    List<Widget> pills,
  ) => CoverFitLayout(
    viewportHeight: constraints.maxHeight,
    maxCoverSize: constraints.maxWidth - 2 * (NowPlayingGaps.pageSide + NowPlayingGaps.coverSide),
    minCoverSize: _coverMinSize,
    gapAboveCover: AppSpacing.sm,
    gapBelowCover: 0,
    top: _head(),
    cover: _cover(),
    bottom: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            NowPlayingGaps.partInset,
            NowPlayingGaps.title,
            AppSpacing.xs,
            0,
          ),
          child: _part(OpeningPart.title, NowPlayingTitle(songId: widget.songId)),
        ),
        if (tagRow != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: NowPlayingGaps.partInset,
              top: NowPlayingGaps.tagTouch,
              end: NowPlayingGaps.partInset,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: _part(OpeningPart.title, tagRow),
            ),
          ),
        _part(
          OpeningPart.seekBar,
          NowPlayingSeekBar(
            gapAbove: tagRow == null
                ? NowPlayingGaps.seek
                : NowPlayingGaps.seek - AiTagChip.touchRoom,
          ),
        ),
        const SizedBox(height: NowPlayingGaps.controls),
        _controls,
        if (pills.isNotEmpty) ...[
          const SizedBox(height: NowPlayingGaps.pills),
          _part(
            OpeningPart.pills,
            constraints.maxHeight < _lowPortraitHeight &&
                    MediaQuery.textScalerOf(context).scale(1) <= _mostTextOnOneScreen
                ? Row(
                    spacing: AppSpacing.sm,
                    children: [for (final pill in pills) Expanded(child: pill)],
                  )
                : EvenButtonRow(gap: AppSpacing.sm, children: pills),
          ),
        ],
        const SizedBox(height: NowPlayingGaps.quick),
        quickActions,
        const SizedBox(height: NowPlayingGaps.bottom),
      ],
    ),
  );

  /// Landscape (review R1-D02: every control was below the screen): the head, cover and quick
  /// actions on the left, the title, tags, seek bar and controls on the right, so all of it
  /// shows without scrolling. At big text sizes the page still scrolls.
  Widget _landscape(
    BoxConstraints constraints,
    Widget quickActions,
    Widget? tagRow,
    List<Widget> pills,
  ) => ConstrainedBox(
    constraints: BoxConstraints(minHeight: constraints.maxHeight),
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: (constraints.maxWidth - 2 * AppSpacing.xl) * _landscapeLeftShare,
            child: CoverFitLayout(
              viewportHeight: constraints.maxHeight,
              maxCoverSize: constraints.maxHeight,
              minCoverSize: _landscapeCoverMinSize,
              gapAboveCover: 0,
              gapBelowCover: AppSpacing.sm,
              top: _head(),
              cover: _cover(),
              bottom: Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: quickActions,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xl),
          // The title at the top and the controls at the bottom, so neither moves when the tags
          // and buttons between them take one line or two.
          Expanded(
            child: Column(
              children: [
                const SizedBox(height: AppSpacing.sm),
                _part(OpeningPart.title, NowPlayingTitle(songId: widget.songId)),
                const SizedBox(height: AppSpacing.xs),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: _part(
                    OpeningPart.title,
                    constraints.maxHeight < _lowLandscapeHeight
                        ? SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(spacing: AppSpacing.sm, children: [?tagRow, ...pills]),
                          )
                        : Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
                            children: [?tagRow, ...pills],
                          ),
                  ),
                ),
                const Spacer(),
                _part(
                  OpeningPart.seekBar,
                  const NowPlayingSeekBar(gapAbove: NowPlayingGaps.landscapeSeek),
                ),
                const SizedBox(height: NowPlayingGaps.landscapeControls),
                _controls,
                const SizedBox(height: AppSpacing.md),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
