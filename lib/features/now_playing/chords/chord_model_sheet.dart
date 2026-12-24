import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/widgets/bottom_sheet_frame.dart';
import '../../../core/widgets/settings_group.dart';
import '../../../data/chords/chords_settings.dart';
import '../../../platform/models.dart' show ChordModel;
import '../now_playing_host.dart';
import 'chords_pane.dart' show chordTimeLeft;
import 'chords_view_model.dart';
import 'song_chord_choice.dart';

extension ChordModelWording on ChordModel {
  String label(AppLocalizations l10n) => switch (this) {
    ChordModel.fast => l10n.chordsModelFast,
    ChordModel.detailed => l10n.chordsModelDetailed,
  };

  String text(AppLocalizations l10n) => switch (this) {
    ChordModel.fast => l10n.chordsModelFastText,
    ChordModel.detailed => l10n.chordsModelDetailedText,
  };
}

/// Opens "Chords of this song". "For every song" leads to Settings › Chords, and Back from there to
/// the chords.
Future<void> showChordModelSheet(BuildContext context, WidgetRef ref, int songId) async {
  final host = ref.read(nowPlayingHostProvider);
  final actions = ref.read(songChordActionsProvider);
  final opensSettings = await showAppBottomSheet<bool>(
    context: context,
    builder: (_) => ChordModelSheet(songId: songId),
  );
  if (opensSettings != true || !context.mounted) return;
  await host.openChordSettings(context);
  await actions.returnFromSettings(songId);
}

/// Fast or Detailed for one song.
class ChordModelSheet extends ConsumerWidget {
  const ChordModelSheet({super.key, required this.songId});

  final int songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final setting = ref.watch(chordsSettingsProvider.select((settings) => settings.model));
    final choice = ref.watch(songChordChoiceProvider(songId));
    void pick(ChordModel? model) {
      if (model != null) ref.read(songChordActionsProvider).pick(songId, model);
    }

    return BottomSheetFrame(
      title: l10n.chordsOfThisSong,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RadioGroup<ChordModel>(
            groupValue: choice?.picked,
            onChanged: pick,
            child: OptionList(
              children: [
                for (final model in ChordModel.values)
                  OptionRadioRow<ChordModel>(
                    value: model,
                    isPicked: choice?.picked == model,
                    title: model.label(l10n),
                    subtitle: _lineOf(
                      l10n,
                      model,
                      choice?.shownWorkOf(model) ?? noChordWork,
                      ref.watch(chordTimeLeftProvider((songId: songId, model: model))),
                    ),
                    subtitleRoomFor: [model.text(l10n)],
                    onPicked: pick,
                  ),
              ],
            ),
          ),
          OptionList(
            children: [
              OptionRow(
                title: l10n.chordsForEverySong,
                subtitle: setting.label(l10n),
                trailing: const Icon(AppIcons.chevronRight),
                onTap: () => Navigator.of(context).pop(true),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _lineOf(
    AppLocalizations l10n,
    ChordModel model,
    ChordWork work,
    Duration? timeLeft,
  ) => switch (work.stage) {
    ChordWorkStage.running => [
      l10n.chordsWorkingOnSong(chordPercent(work)),
      ?chordTimeLeft(l10n, model, timeLeft),
    ].join('\n'),
    ChordWorkStage.waiting => l10n.chordsWaitingForSong,
    ChordWorkStage.failed => l10n.chordsModelFailed,
    ChordWorkStage.ready || ChordWorkStage.stopped || ChordWorkStage.missing => model.text(l10n),
  };
}
