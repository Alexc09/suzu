import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/ai_tag_chip.dart';
import '../../data/database/app_database.dart' show SongNote;
import '../../shared/notes/note_date.dart';

/// Under the title: the style chip and beside it the user's own note, each only when there is one
/// (design tonal-memories.css `.np-tags.has-note`). As high with the note as without it.
class NowPlayingTagRow extends SlottedMultiChildRenderObjectWidget<TagRowPart, RenderBox> {
  const NowPlayingTagRow({super.key, this.chip, this.note});

  final Widget? chip;

  /// A [NowPlayingNote].
  final Widget? note;

  @override
  Iterable<TagRowPart> get slots => TagRowPart.values;

  @override
  Widget? childForSlot(TagRowPart slot) => switch (slot) {
    TagRowPart.chip => chip,
    TagRowPart.note => note,
  };

  @override
  SlottedContainerRenderObjectMixin<TagRowPart, RenderBox> createRenderObject(
    BuildContext context,
  ) => _RenderTagRow(Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderTagRow).textDirection = Directionality.of(context);
}

/// What a [NowPlayingTagRow] can hold.
enum TagRowPart { chip, note }

typedef _Places = ({Size size, BoxConstraints chip, BoxConstraints note, bool showsNote});

/// The chip has its full width, and the note what is left of the line. A chip on two lines gives the
/// note its smallest width when that costs no third line. With no room at all (large text) the note
/// is not drawn: Song info has it too.
class _RenderTagRow extends RenderBox
    with SlottedContainerRenderObjectMixin<TagRowPart, RenderBox> {
  _RenderTagRow(this._textDirection);

  static const double _gap = AppSpacing.sm;
  static const double _minNoteWidth = AppSizes.minTouchTarget;

  /// On the line that scrolls sideways, so that the buttons after a long note stay near.
  static const double _maxNoteWidthInScroll = 160;

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  bool _showsNote = false;

  RenderBox? get _chip => childForSlot(TagRowPart.chip);
  RenderBox? get _note => childForSlot(TagRowPart.note);

  @override
  Iterable<RenderBox> get children => [?_chip, ?_note];

  _Places _placesIn(double maxWidth) {
    final chip = _chip;
    final note = _note;
    var chipRoom = BoxConstraints(maxWidth: maxWidth);
    var chipSize = chip?.getDryLayout(chipRoom) ?? Size.zero;
    final gap = chip == null ? 0.0 : _gap;
    if (note == null) {
      return (size: chipSize, chip: chipRoom, note: const BoxConstraints(), showsNote: false);
    }
    final leftForChip = maxWidth - gap - _minNoteWidth;
    if (chip != null && chipSize.width > leftForChip && leftForChip > 0) {
      final narrowRoom = BoxConstraints(maxWidth: leftForChip);
      final narrow = chip.getDryLayout(narrowRoom);
      if (narrow.height == chipSize.height) (chipRoom, chipSize) = (narrowRoom, narrow);
    }
    final left = maxWidth - gap - chipSize.width;
    final showsNote = chip == null || left >= _minNoteWidth;
    final noteRoom = BoxConstraints(
      maxWidth: switch (showsNote) {
        false => _minNoteWidth,
        true when left == double.infinity => _maxNoteWidthInScroll,
        true => left,
      },
    );
    if (!showsNote) return (size: chipSize, chip: chipRoom, note: noteRoom, showsNote: false);
    final noteSize = note.getDryLayout(noteRoom);
    return (
      size: Size(
        chipSize.width + gap + noteSize.width,
        noteSize.height > chipSize.height ? noteSize.height : chipSize.height,
      ),
      chip: chipRoom,
      note: noteRoom,
      showsNote: true,
    );
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _chip?.getMinIntrinsicWidth(double.infinity) ?? (_note == null ? 0 : _minNoteWidth);

  @override
  double computeMaxIntrinsicWidth(double height) => _placesIn(double.infinity).size.width;

  @override
  double computeMinIntrinsicHeight(double width) => _placesIn(width).size.height;

  @override
  double computeMaxIntrinsicHeight(double width) => _placesIn(width).size.height;

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) =>
      constraints.constrain(_placesIn(constraints.maxWidth).size);

  @override
  void performLayout() {
    final places = _placesIn(constraints.maxWidth);
    _showsNote = places.showsNote;
    _chip?.layout(places.chip, parentUsesSize: true);
    _note?.layout(places.note, parentUsesSize: true);
    size = constraints.constrain(places.size);
    final isLtr = _textDirection == TextDirection.ltr;
    if (_chip case final chip?) _put(chip, atStart: isLtr);
    if (_note case final note?) _put(note, atStart: _chip == null ? isLtr : !isLtr);
  }

  /// At the left ([atStart]) or the right end, halfway up.
  void _put(RenderBox child, {required bool atStart}) =>
      (child.parentData! as BoxParentData).offset = Offset(
        atStart ? 0 : size.width - child.size.width,
        (size.height - child.size.height) / 2,
      );

  Iterable<RenderBox> get _drawn => [?_chip, if (_showsNote) ?_note];

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final child in _drawn) {
      context.paintChild(child, offset + (child.parentData! as BoxParentData).offset);
    }
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) => _drawn.forEach(visitor);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final child in _drawn) {
      final isHit = result.addWithPaintOffset(
        offset: (child.parentData! as BoxParentData).offset,
        position: position,
        hitTest: (result, position) => child.hitTest(result, position: position),
      );
      if (isHit) return true;
    }
    return false;
  }
}

/// The note on the song playing, small and in italics, cut with "…" (`.np-note`). 32 high with a
/// touch area of 48, as the style chip.
class NowPlayingNote extends StatelessWidget {
  const NowPlayingNote({super.key, required SongNote this.note, required this.onTap});

  /// Keeps the row's height, with nothing to see, while the next song's note is loading.
  const NowPlayingNote.room({super.key}) : note = null, onTap = null;

  final SongNote? note;
  final VoidCallback? onTap;

  static const double _side = 6;
  static const double _iconSize = 17;
  static const double _iconGap = 6;

  /// As the chip's, so one line of text is as high at every text size.
  static const double _aboveWords = 6;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final note = this.note;
    final style = AppNoteText.playing.copyWith(color: colors.onSurfaceVariant);
    final line = Container(
      constraints: const BoxConstraints(
        minHeight: AppSizes.chipHeight,
        minWidth: AppSizes.minTouchTarget,
      ),
      padding: const EdgeInsets.symmetric(horizontal: _side, vertical: _aboveWords),
      margin: const EdgeInsets.symmetric(vertical: AiTagChip.touchRoom),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(AppIcons.editNote, size: _iconSize, color: colors.primary),
          const SizedBox(width: _iconGap),
          Flexible(
            child: Text(
              note?.words ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
              // Words in another script don't make the row higher.
              strutStyle: StrutStyle.fromTextStyle(style, forceStrutHeight: true),
            ),
          ),
        ],
      ),
    );
    if (note == null) {
      return Visibility(
        visible: false,
        maintainSize: true,
        maintainAnimation: true,
        maintainState: true,
        child: line,
      );
    }
    return Semantics(
      button: true,
      label: AppLocalizations.of(
        context,
      ).songNotePlaying(note.words, noteDate(context, note.writtenAt)),
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(onTap: onTap, behavior: HitTestBehavior.opaque, child: line),
    );
  }
}
