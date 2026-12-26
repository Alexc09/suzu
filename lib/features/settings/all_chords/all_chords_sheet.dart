import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/l10n/word_in_sentence.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/widgets/bottom_sheet_frame.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/save_or_tell.dart';
import '../../../core/widgets/settings_group.dart';
import '../../../data/chords/chords_settings.dart';
import '../../../data/library_chords/library_chords_controller.dart';
import '../../../data/library_chords/library_chords_plan.dart';
import '../../../data/providers.dart';
import '../../../platform/models.dart' show ChordModel;
import '../../../platform/providers.dart';
import '../analysis_settings_view_model.dart';
import '../app_settings_view_model.dart';
import '../settings_parts.dart';
import 'all_chords_words.dart';

/// Asks which chords, then starts the run.
Future<void> showAllChordsSheet(BuildContext context, WidgetRef ref) async {
  final run = ref.read(libraryChordsProvider.notifier);
  final library = ref.read(libraryServiceProvider);
  final model = await showAppBottomSheet<ChordModel>(
    context: context,
    builder: (_) => const AllChordsSheet(),
  );
  if (model == null || !context.mounted) return;
  final isChargingOnly = ref
      .read(analysisSettingsProvider.notifier)
      .isChargingOnly(ref.read(appSettingsProvider).analysisStart);
  final isStarted = await saveOrTell(context, () async {
    await run.start(model, onlyWhileCharging: isChargingOnly);
    return true;
  });
  if (isStarted == null) return;
  // Its progress shows as a notification. Android asks nothing when it is already allowed.
  await library.requestNotificationPermission();
}

/// "Analyse chords for all songs": Fast or Detailed, how long it takes, and which songs are left out.
/// Pops the model on Start.
class AllChordsSheet extends ConsumerStatefulWidget {
  const AllChordsSheet({super.key});

  @override
  ConsumerState<AllChordsSheet> createState() => _AllChordsSheetState();
}

class _AllChordsSheetState extends ConsumerState<AllChordsSheet> {
  ChordModel _model = ChordModel.fast;

  void _pick(ChordModel? model) => setState(() => _model = model ?? _model);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final songs = ref.watch(songsWithChordModelsProvider).value ?? const [];
    final tuning = ref.watch(tuningProvider).libraryChords;
    final run = ref.watch(libraryChordsProvider);
    final plans = {
      for (final model in ChordModel.values)
        model: libraryChordsPlanOf(songs, model, tuning: tuning, givenUpIds: run.givenUpIds),
    };
    final plan = plans[_model]!;
    String textOf(ChordModel model) {
      final wanted = plans[model]!.songs;
      final speeds = run.workPerMusic;
      final seconds = libraryChordsSecondsPerSong(
        wanted,
        model,
        tuning: tuning,
        workPerMusic: speeds,
      );
      final minutes = libraryChordsMinutes(wanted, model, tuning: tuning, workPerMusic: speeds);
      return [
        switch (model) {
          ChordModel.fast => l10n.allChordsFastText(seconds),
          ChordModel.detailed => l10n.allChordsDetailedText,
        },
        if (wanted.isNotEmpty)
          minutes == 0
              ? l10n.allChordsAllSongsUnderAMinute(wanted.length)
              : l10n.allChordsAllSongs(wanted.length, allChordsTime(l10n, minutes)),
      ].join('\n');
    }

    final analysisStart = ref.watch(appSettingsProvider.select((s) => s.analysisStart));
    ref.watch(analysisSettingsProvider);
    final isChargingOnly = ref
        .read(analysisSettingsProvider.notifier)
        .isChargingOnly(analysisStart);
    final shownModel = ref.watch(chordsSettingsProvider.select((settings) => settings.model));
    final hasSongs = plan.songs.isNotEmpty;
    return BottomSheetFrame(
      title: l10n.allChordsTitle,
      subtitle: hasSongs
          ? joinSentences(l10n, [
              l10n.allChordsMissing(plan.songs.length, chordModelName(l10n, _model)),
              if (plan.readyCount > 0) l10n.allChordsHaveThem(plan.readyCount),
            ])
          : l10n.allChordsNoneMissing(chordModelName(l10n, _model)),
      footer: SheetActions(
        gap: AppSpacing.md,
        children: [
          PillButton(
            label: l10n.allChordsCancel,
            style: PillButtonStyle.tonal,
            onPressed: () => Navigator.of(context).pop(),
          ),
          PillButton(
            label: l10n.allChordsStart(plan.songs.length),
            icon: AppIcons.autoAwesome,
            onPressed: hasSongs ? () => Navigator.of(context).pop(_model) : null,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RadioGroup<ChordModel>(
            groupValue: _model,
            onChanged: _pick,
            child: OptionList(
              children: [
                for (final model in ChordModel.values)
                  OptionRadioRow<ChordModel>(
                    value: model,
                    isPicked: model == _model,
                    title: chordModelName(l10n, model),
                    subtitle: textOf(model),
                    onPicked: _pick,
                  ),
              ],
            ),
          ),
          SettingsInfoCard(
            facts: [
              if (hasSongs)
                (
                  icon: AppIcons.batteryChargingFull,
                  title: l10n.allChordsBattery,
                  text: isChargingOnly ? l10n.allChordsBatteryCharging : l10n.allChordsBatteryText,
                ),
              if (plan.tooLongCount > 0)
                (
                  icon: AppIcons.schedule,
                  title: l10n.allChordsLeftOut(
                    plan.tooLongCount,
                    allChordsLongest(l10n, tuning.longestSongMinutes),
                  ),
                  text: l10n.allChordsLeftOutText(plan.tooLongCount),
                ),
              if (plan.unreadableCount > 0)
                (
                  icon: AppIcons.info,
                  title: l10n.allChordsUnreadable(plan.unreadableCount),
                  text: l10n.allChordsUnreadableText,
                ),
              if (hasSongs && _model != shownModel)
                (
                  icon: AppIcons.info,
                  title: l10n.allChordsOtherShown(chordModelName(l10n, shownModel)),
                  text: l10n.allChordsOtherShownText(chordModelName(l10n, _model)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
