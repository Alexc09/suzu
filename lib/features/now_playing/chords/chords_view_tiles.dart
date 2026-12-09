import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/pressable.dart';
import '../../../data/chords/chord_names.dart';
import '../../../data/chords/chord_quality.dart';
import '../../../data/chords/chord_shapes.dart';
import '../../../data/chords/chords_settings.dart';
import 'chord_colors.dart';
import 'chord_instrument_wording.dart';
import 'chord_name_text.dart';
import 'chord_shape_view.dart';

const PlayedChord _cMajor = (root: 0, quality: '', bass: null);
const ChordKey _cMajorKey = ChordKey(0);

/// Guitar, Piano, Bass and Ukulele, each with a drawn C chord.
class InstrumentTiles extends StatelessWidget {
  const InstrumentTiles({
    super.key,
    required this.picked,
    required this.isLeftHanded,
    required this.onPicked,
  });

  final ChordInstrument picked;
  final bool isLeftHanded;
  final ValueChanged<ChordInstrument> onPicked;

  @override
  Widget build(BuildContext context) => _TileGrid(
    tiles: [
      for (final instrument in ChordInstrument.values)
        _Tile(
          label: instrument.label(AppLocalizations.of(context)),
          isPicked: instrument == picked,
          onTap: () => onPicked(instrument),
          picture: ChordShapeView(
            chord: _cMajor,
            chordKey: _cMajorKey,
            instrument: instrument,
            isLeftHanded: isLeftHanded && instrument.canBeLeftHanded,
            size: ChordShapeSize.tight,
            isOnAccent: instrument == picked,
          ),
        ),
    ],
  );
}

/// Table and Big letters.
class OverviewTiles extends StatelessWidget {
  const OverviewTiles({super.key, required this.picked, required this.onPicked});

  final ChordOverview picked;
  final ValueChanged<ChordOverview> onPicked;

  static const double _letterSize = 72;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isBig = picked == ChordOverview.bigLetters;
    return _TileGrid(
      tiles: [
        _Tile(
          label: l10n.chordsStyleTable,
          isPicked: !isBig,
          onTap: () => onPicked(ChordOverview.table),
          picture: _TablePicture(isPicked: !isBig),
        ),
        _Tile(
          label: l10n.chordsBigLetters,
          isPicked: isBig,
          onTap: () => onPicked(ChordOverview.bigLetters),
          picture: Center(
            child: ChordNameText(
              chordName(_cMajor, _cMajorKey),
              size: _letterSize,
              color: isBig ? colors.onPrimary : colors.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}

/// Two in a row, equally high.
class _TileGrid extends StatelessWidget {
  const _TileGrid({required this.tiles});

  final List<Widget> tiles;

  static const double _gap = 10;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpacing.listSide, 0, AppSpacing.listSide, AppSpacing.md),
    child: Column(
      spacing: _gap,
      children: [
        for (var first = 0; first < tiles.length; first += 2)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: _gap,
              children: [for (final tile in tiles.skip(first).take(2)) Expanded(child: tile)],
            ),
          ),
      ],
    ),
  );
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.label,
    required this.isPicked,
    required this.onTap,
    required this.picture,
  });

  final String label;
  final bool isPicked;
  final VoidCallback onTap;
  final Widget picture;

  static const BorderRadius _radius = BorderRadius.all(Radius.circular(20));
  static const double _pictureHeight = 92;
  static const EdgeInsets _padding = EdgeInsets.fromLTRB(10, 14, 10, 12);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: isPicked,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        borderRadius: _radius,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: isPicked ? colors.primary : ChordColors.of(context).tile,
            borderRadius: _radius,
          ),
          child: Padding(
            padding: _padding,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              spacing: AppSpacing.sm,
              children: [
                SizedBox(height: _pictureHeight, width: double.infinity, child: picture),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: AppChordsText.tile.copyWith(
                    color: isPicked ? colors.onPrimary : colors.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A small table of chords.
class _TablePicture extends StatelessWidget {
  const _TablePicture({required this.isPicked});

  final bool isPicked;

  static const List<List<String>> _rows = [
    ['C', '', 'G', ''],
    ['F', '', '', ''],
    ['G', '', 'C', ''],
  ];
  static const (int, int) _now = (0, 2);
  static const double _maxWidth = 136;
  static const double _gap = 4;
  static const double _radius = 7;
  static const double _nameSize = 14;
  static const double _boxOpacity = 0.14;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ink = isPicked ? colors.onPrimary : colors.onSurface;
    final fill = isPicked ? colors.onPrimary : colors.primary;
    final onFill = isPicked ? colors.primary : colors.onPrimary;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        child: Column(
          spacing: _gap,
          children: [
            for (final (row, names) in _rows.indexed)
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: _gap,
                  children: [
                    for (final (column, name) in names.indexed)
                      Expanded(
                        child: Container(
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.only(left: _radius),
                          decoration: BoxDecoration(
                            color: (row, column) == _now
                                ? fill
                                : ink.withValues(alpha: _boxOpacity),
                            borderRadius: BorderRadius.circular(_radius),
                          ),
                          child: Text(
                            name,
                            textScaler: TextScaler.noScaling,
                            style: AppChordsText.stripName(
                              _nameSize,
                            ).copyWith(color: (row, column) == _now ? onFill : ink),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
