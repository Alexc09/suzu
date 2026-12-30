import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/glass/glass.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/bottom_sheet_frame.dart';
import '../../../core/widgets/settings_group.dart';
import '../../../data/chords/chord_quality.dart';
import '../../../data/chords/chords_settings.dart';
import 'chords_view_tiles.dart';

/// Opens "Chords view". A pick changes the view at once and the sheet stays open.
Future<void> showChordsViewSheet(BuildContext context) =>
    showAppBottomSheet<void>(context: context, builder: (_) => const ChordsViewSheet());

/// Shapes (instrument, style, capo, left-handed) or Overview (only the chords).
class ChordsViewSheet extends ConsumerWidget {
  const ChordsViewSheet({super.key});

  static const EdgeInsets _choicePadding = EdgeInsets.fromLTRB(
    AppSpacing.listSide,
    AppSpacing.xs,
    AppSpacing.listSide,
    AppSpacing.md,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(chordsSettingsProvider);
    final change = ref.read(chordsSettingsProvider.notifier).change;
    final instrument = settings.instrument;
    return BottomSheetFrame(
      title: l10n.chordsViewTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: _choicePadding,
            child: GlassChoice<bool>(
              semanticLabel: l10n.chordsGroupsLabel,
              options: [(false, l10n.chordsShapes), (true, l10n.chordsOverview)],
              picked: settings.isOverview,
              onPicked: (isOverview) => change((s) => s.copyWith(isOverview: isOverview)),
            ),
          ),
          if (settings.isOverview) ...[
            OverviewTiles(
              picked: settings.overview,
              onPicked: (overview) => change((s) => s.copyWith(overview: overview)),
            ),
            if (settings.overview == ChordOverview.table)
              _LabelledChoice<ChordTableLabels>(
                label: l10n.chordsInTable,
                options: [
                  (ChordTableLabels.chords, l10n.chordsTitle),
                  (ChordTableLabels.both, l10n.chordsInTableBoth),
                  (ChordTableLabels.numbers, l10n.chordsInTableNumbers),
                ],
                picked: settings.tableLabels,
                onPicked: (labels) => change((s) => s.copyWith(tableLabels: labels)),
              ),
          ] else ...[
            InstrumentTiles(
              picked: instrument,
              isLeftHanded: settings.isLeftHanded,
              onPicked: (instrument) => change((s) => s.copyWith(instrument: instrument)),
            ),
            _LabelledChoice<ChordStyle>(
              label: l10n.chordsStyle,
              options: [
                (ChordStyle.bigChord, l10n.chordsStyleBig),
                (ChordStyle.cards, l10n.chordsStyleCards),
                (ChordStyle.table, l10n.chordsStyleTable),
              ],
              picked: settings.style,
              onPicked: (style) => change((s) => s.copyWith(style: style)),
            ),
            if (instrument.hasCapo || instrument.canBeLeftHanded)
              SettingsGroup(
                label: '',
                children: [
                  if (instrument.hasCapo)
                    _CapoRow(
                      fret: settings.capo,
                      onChanged: (fret) => change((s) => s.withCapo(fret)),
                    ),
                  if (instrument.canBeLeftHanded)
                    _LeftHandedRow(
                      isOn: settings.isLeftHanded,
                      onChanged: (isOn) => change((s) => s.copyWith(isLeftHanded: isOn)),
                    ),
                ],
              ),
          ],
          _LabelledChoice<ChordNotation>(
            label: l10n.chordsNotation,
            options: [
              for (final notation in ChordNotation.values) (notation, _examplesOf(notation)),
            ],
            spokenOf: (notation) => switch (notation) {
              ChordNotation.full => l10n.chordsNotationFull,
              ChordNotation.jazz => l10n.chordsNotationJazz,
            },
            picked: settings.notation,
            onPicked: (notation) => change((s) => s.copyWith(notation: notation)),
          ),
        ],
      ),
    );
  }

  /// "Cmaj7, Cdim".
  static String _examplesOf(ChordNotation notation) => [
    for (final quality in const ['M7', 'dim']) 'C${ChordQuality.of(quality).text(notation)}',
  ].join(', ');
}

/// A small heading, and under it the words to pick from.
class _LabelledChoice<T> extends StatelessWidget {
  const _LabelledChoice({
    required this.label,
    required this.options,
    required this.picked,
    required this.onPicked,
    this.spokenOf,
  });

  final String label;
  final List<(T, String)> options;
  final T picked;
  final ValueChanged<T> onPicked;
  final String Function(T value)? spokenOf;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        child: Text(
          label,
          style: context.appText.groupLabel.copyWith(color: context.colors.primary),
        ),
      ),
      Padding(
        padding: ChordsViewSheet._choicePadding,
        child: GlassChoice<T>(
          semanticLabel: label,
          options: options,
          picked: picked,
          onPicked: onPicked,
          spokenOf: spokenOf,
        ),
      ),
    ],
  );
}

class _LeftHandedRow extends StatelessWidget {
  const _LeftHandedRow({required this.isOn, required this.onChanged});

  final bool isOn;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SettingsSwitchRow(
      title: l10n.chordsLeftHanded,
      subtitle: l10n.chordsLeftHandedText,
      value: isOn,
      onChanged: onChanged,
    );
  }
}

/// Off to fret 7. With large text the buttons go under the words.
class _CapoRow extends StatelessWidget {
  const _CapoRow({required this.fret, required this.onChanged});

  final int fret;
  final ValueChanged<int> onChanged;

  static const double _valueMinWidth = 56;
  static const double _buttonsBesideMaxScale = 1.3;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final stepper = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: l10n.chordsCapoDown,
          icon: const Icon(AppIcons.remove),
          onPressed: fret > 0 ? () => onChanged(fret - 1) : null,
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: _valueMinWidth),
          child: Semantics(
            liveRegion: true,
            child: Text(
              fret == 0 ? l10n.chordsCapoOff : l10n.chordsCapoFret(fret),
              textAlign: TextAlign.center,
              style: AppChordsText.tile.copyWith(
                color: context.colors.onSurface,
                fontFeatures: AppFonts.tabularFigures,
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: l10n.chordsCapoUp,
          icon: const Icon(AppIcons.add),
          onPressed: fret < maxCapoFret ? () => onChanged(fret + 1) : null,
        ),
      ],
    );
    final isBeside = MediaQuery.textScalerOf(context).scale(1) <= _buttonsBesideMaxScale;
    return OptionRow(
      title: l10n.chordsCapo,
      subtitle: l10n.chordsCapoText,
      trailing: isBeside ? stepper : null,
      below: isBeside ? null : stepper,
    );
  }
}
