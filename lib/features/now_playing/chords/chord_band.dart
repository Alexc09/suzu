import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/keeps_its_room.dart';
import '../../../data/chords/chord_shapes.dart';
import 'chord_colors.dart';
import 'chord_moment.dart';
import 'chord_shape_view.dart';
import 'chords_frame.dart';
import 'next_chord_count.dart';

/// The chord now and the next one with their fingerings (tonal-chords-band.js): a low band above the
/// table, or a column beside it in landscape. Overview has no fingerings.
class ChordBand extends StatelessWidget {
  const ChordBand({super.key, required this.moment, required this.room});

  final ChordMoment moment;
  final ChordsRoom room;

  static const double _gap = 8;
  static const double _lowestGap = 6;
  static const double _largeTextHeight = 130;
  static const double _largeTextNextWidth = 140;
  static const double _overviewNextWidth = 124;
  static const double _nextMinWidth = 104;
  static const double _nextMaxWidth = 132;
  static const double _nextShare = 0.32;

  bool get _isOverview => moment.chords.settings.isOverview;
  bool get _isPiano => moment.chords.instrument == ChordInstrument.piano;

  double get _height => _isOverview
      ? 76
      : room == ChordsRoom.low
      ? (_isPiano ? 116 : 104)
      : 130;

  double _nextWidth(double bandWidth) => _isOverview
      ? _overviewNextWidth
      : _isPiano
      ? _nextMinWidth
      : (bandWidth * _nextShare).clamp(_nextMinWidth, _nextMaxWidth);

  @override
  Widget build(BuildContext context) {
    final now = _BandNow(moment: moment, room: room);
    final next = _BandNext(moment: moment, room: room);
    Widget columns(double nextWidth) => Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: _gap,
      children: [
        Expanded(child: now),
        SizedBox(width: nextWidth, child: next),
      ],
    );
    return switch (room) {
      ChordsRoom.landscape || ChordsRoom.lowestLandscape => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: room == ChordsRoom.lowestLandscape ? _lowestGap : _gap,
        children: [
          Expanded(child: now),
          next,
        ],
      ),
      ChordsRoom.largeText => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _largeTextHeight),
        child: IntrinsicHeight(child: columns(_largeTextNextWidth)),
      ),
      ChordsRoom.normal || ChordsRoom.low => SizedBox(
        height: _height,
        child: LayoutBuilder(
          builder: (context, constraints) => columns(_nextWidth(constraints.maxWidth)),
        ),
      ),
    };
  }
}

class _BandNow extends StatelessWidget {
  const _BandNow({required this.moment, required this.room});

  final ChordMoment moment;
  final ChordsRoom room;

  static const double _shapeGap = 4;
  static const double _soundsGap = 2;
  static const double _keysMaxWidth = 232;
  static const double _largeTextKeysHeight = 66;
  static const double _landscapeMinHeight = 106;
  static const double _lowestMinHeight = 90;

  /// A name with a smaller rest (Cmaj7) is about 1.15 of its size high, a plain one (C) 1.08.
  static const double _keysNameHeight = 1.16;

  bool get _isPiano => moment.chords.instrument == ChordInstrument.piano;
  bool get _isOverview => moment.chords.settings.isOverview;
  bool get _isLandscape => room.isSideways;
  bool get _isLowest => room == ChordsRoom.lowestLandscape;

  double get _nameSize {
    if (_isOverview) return _isLowest ? 80 : (_isLandscape ? 96 : 56);
    if (_isPiano) return room == ChordsRoom.low || _isLowest ? 34 : 48;
    if (room != ChordsRoom.low) return 56;
    return moment.chords.hasLineAt(moment.item) ? 40 : 50;
  }

  Size get _shapeSize => switch (room) {
    ChordsRoom.normal => const Size(126, 106),
    ChordsRoom.low => const Size(118, 100),
    ChordsRoom.largeText => const Size(102, 88),
    ChordsRoom.landscape || ChordsRoom.lowestLandscape => const Size(150, 136),
  };

  @override
  Widget build(BuildContext context) {
    final item = moment.item;
    final hasSounds = moment.chords.hasLineAt(item);
    // Large words do not fit beside the neck.
    final isSoundsBelow = hasSounds && room == ChordsRoom.largeText;
    final sounds = ShapeLine(
      chords: moment.chords,
      item: item,
      style: room == ChordsRoom.low ? AppChordsText.note : AppChordsText.smallSoundsLike,
      textAlign: TextAlign.start,
    );
    final words = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ArrivingChord(
          moment: moment,
          child: ItemName(
            chords: moment.chords,
            item: item,
            size: _nameSize,
            // Above the keys: as high for every name, so that the keys don't move.
            height: _isPiano && !_isOverview ? _nameSize * _keysNameHeight : null,
            noChordStyle: AppChordsText.bandNoChord,
            color: ChordColors.of(context).text,
            alignment: Alignment.centerLeft,
          ),
        ),
        if (hasSounds && !isSoundsBelow) ...[const SizedBox(height: _soundsGap), sounds],
      ],
    );
    if (_isOverview || item.isNoChord) {
      return Align(alignment: Alignment.centerLeft, child: words);
    }
    final held = HeldShape(
      chords: moment.chords,
      item: item,
      size: _isPiano ? ChordShapeSize.large : ChordShapeSize.tight,
    );
    // The keyboard stays still; only its keys change.
    final shape = _isPiano ? held : ArrivingChord(moment: moment, child: held);
    if (_isPiano) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: _shapeGap,
        children: [
          words,
          if (room == ChordsRoom.largeText)
            SizedBox(height: _largeTextKeysHeight, width: _keysMaxWidth, child: shape)
          else
            Expanded(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: _isLandscape ? double.infinity : _keysMaxWidth,
                ),
                child: shape,
              ),
            ),
        ],
      );
    }
    final beside = Row(
      spacing: _shapeGap,
      children: [
        Expanded(child: words),
        SizedBox(
          width: _shapeSize.width,
          height: _isLandscape ? null : _shapeSize.height,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: _shapeSize.height),
            child: shape,
          ),
        ),
      ],
    );
    return ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: _isLowest ? _lowestMinHeight : (_isLandscape ? _landscapeMinHeight : 0),
      ),
      child: isSoundsBelow
          ? Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: _soundsGap,
              children: [beside, sounds],
            )
          : beside,
    );
  }
}

class _BandNext extends StatelessWidget {
  const _BandNext({required this.moment, required this.room});

  final ChordMoment moment;
  final ChordsRoom room;

  static const EdgeInsets _padding = EdgeInsets.all(6);
  static const EdgeInsets _landscapePadding = EdgeInsets.symmetric(vertical: 8, horizontal: 12);
  static const EdgeInsets _lowestPadding = EdgeInsets.symmetric(vertical: 4, horizontal: 12);
  static const double _landscapeMinHeight = 76;
  static const double _lowestMinHeight = 48;
  static const Size _landscapeShape = Size(68, 60);
  static const Size _lowestShape = Size(68, 40);
  static const double _landscapeCountWidth = 84;
  static const double _landscapeGap = 8;
  static const double _gap = 3;
  static const double _labelGap = 5;
  static const double _countGap = 4;

  bool get _hasShape => !moment.chords.settings.isOverview && room != ChordsRoom.largeText;

  Widget _name(BuildContext context, {required double size, required double height}) => ItemName(
    chords: moment.chords,
    item: moment.next!,
    size: size,
    height: height,
    noChordStyle: AppChordsText.bandNextNoChord,
    color: ChordColors.of(context).pale,
    canShorten: true,
    alignment: room == ChordsRoom.largeText ? Alignment.center : Alignment.centerLeft,
  );

  @override
  Widget build(BuildContext context) {
    final isLandscape = room.isSideways;
    final isLowest = room == ChordsRoom.lowestLandscape;
    final tile = NextChordFrame(
      moment: moment,
      padding: isLowest
          ? _lowestPadding
          : isLandscape
          ? _landscapePadding
          : _padding,
      child: moment.next == null ? const SizedBox.shrink() : _content(context),
    );
    if (isLandscape) {
      return ConstrainedBox(
        constraints: BoxConstraints(minHeight: isLowest ? _lowestMinHeight : _landscapeMinHeight),
        child: tile,
      );
    }
    final first = ChordMoment(chords: moment.chords, song: moment.song, index: 0);
    if (room != ChordsRoom.largeText || moment.next != null || first.next == null) return tile;
    // At the end of the song the tile keeps its height, so that the keys beside it don't move.
    return Stack(
      alignment: Alignment.center,
      children: [
        KeepsItsRoom(
          isVisible: false,
          child: _BandNext(moment: first, room: room),
        ),
        Positioned.fill(child: tile),
      ],
    );
  }

  Widget _content(BuildContext context) {
    final label = Text(
      AppLocalizations.of(context).chordsNext,
      style: AppChordsText.note.copyWith(color: ChordColors.of(context).pale),
    );
    final shape = HeldShape(chords: moment.chords, item: moment.next!, size: ChordShapeSize.small);
    final count = NextChordCount(
      timeline: moment.chords.timeline,
      song: moment.song,
      index: moment.index,
      gap: _countGap,
      style: AppChordsText.smallCount,
      hasDots: room != ChordsRoom.low,
    );
    final nameBesideLabel = Row(
      spacing: _labelGap,
      children: [
        label,
        Expanded(child: _name(context, size: 28, height: 30)),
      ],
    );
    if (room.isSideways) {
      final isLowest = room == ChordsRoom.lowestLandscape;
      return Row(
        spacing: _landscapeGap,
        children: [
          Expanded(
            child: isLowest
                ? nameBesideLabel
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [label, _name(context, size: 32, height: 34)],
                  ),
          ),
          if (_hasShape)
            SizedBox.fromSize(size: isLowest ? _lowestShape : _landscapeShape, child: shape),
          SizedBox(width: _landscapeCountWidth, child: count),
        ],
      );
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: _gap,
      children: [
        if (room == ChordsRoom.largeText) ...[
          label,
          _name(context, size: 40, height: 44),
        ] else
          nameBesideLabel,
        if (_hasShape) Expanded(child: shape),
        count,
      ],
    );
  }
}
