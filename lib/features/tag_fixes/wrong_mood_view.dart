import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/widgets/option_rows.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/format/artist_name.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/widgets/empty_state.dart';
import 'package:music_player/core/widgets/list_skeleton.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/logic/labels.dart';

import 'ai_guess_card.dart';
import 'choice_rows.dart';
import 'family_fix.dart';
import 'family_fix_actions.dart';
import 'tag_fix_wording.dart';
import 'wrong_tag_frame.dart';

/// The moods to show, by name in the order Song info shows them, and the ones the AI gave.
typedef MoodSheetPick = ({List<String> moods, List<String> aiMoods});

/// "Wrong mood?" inside the Song info sheet: any number of moods can fit, so each is a switch, and nothing is saved before
/// "Save mood" ([onSave]; the flow in `family_fix_flow.dart` saves it).
class WrongMoodView extends ConsumerStatefulWidget {
  const WrongMoodView({
    super.key,
    required this.songId,
    required this.onBack,
    required this.onSave,
  });

  final int songId;
  final VoidCallback onBack;
  final ValueChanged<MoodSheetPick> onSave;

  @override
  ConsumerState<WrongMoodView> createState() => _WrongMoodViewState();
}

class _WrongMoodViewState extends ConsumerState<WrongMoodView> {
  /// The switches that are on; null until the user changes one.
  Set<String>? _changed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(familyFixDataProvider((songId: widget.songId, family: TagFamily.mood)));
    final data = state.value;
    final shown = {...?data?.view.tags};
    final picked = _changed ?? shown;
    return WrongTagFrame(
      title: l10n.tagFamilyFixTitle(TagFamily.mood.name),
      subtitle: data == null
          ? null
          : l10n.tagFixSongLine(data.title, shownArtist(data.artist, l10n.unknownArtist)),
      onBack: widget.onBack,
      footer: data == null
          ? null
          : PillButton(
              label: l10n.tagFixSaveMood,
              onPressed: setEquals(picked, shown)
                  ? null
                  : () => widget.onSave((
                      moods: [
                        for (final SongMood(:name) in moodsInOrder(
                          SongMood.values.where((mood) => picked.contains(mood.name)),
                          data.scores,
                        ))
                          name,
                      ],
                      aiMoods: data.view.aiTags,
                    )),
            ),
      child: switch (state) {
        AsyncValue(:final value?) => _body(l10n, value, picked),
        AsyncError() => EmptyState(icon: AppIcons.errorIcon, title: l10n.tagFixLoadError),
        _ => const ListSkeleton(rowCount: 4),
      },
    );
  }

  Widget _body(AppLocalizations l10n, FamilyFixData data, Set<String> picked) {
    final view = data.view;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AiGuessCard(
          children: [
            AiGuessValue(familyTagsText(l10n, TagFamily.mood, view.aiTags)),
            AiGuessNote(l10n.tagFamilyMoodRule(percentOf(data.tuning.moodMinScore))),
          ],
        ),
        SheetGroupLabel(l10n.tagFamilyTurnOnMoods),
        ChoiceGroup(
          children: [
            for (final SongMood(:name) in SongMood.values)
              MergeSemantics(
                child: _moodRow(l10n, name, view.scoreByTag[name], picked),
              ),
          ],
        ),
        ChoiceGroup(
          children: [
            ChoiceRow(
              title: l10n.tagFixNone,
              subtitle: l10n.tagFamilyNoneDetail(TagFamily.mood.name),
              isSelected: picked.isEmpty,
              onTap: () => setState(() => _changed = const {}),
            ),
          ],
        ),
        SheetNote(icon: AppIcons.smartphone, text: l10n.tagFixStaysInApp, top: 0),
      ],
    );
  }

  Widget _moodRow(AppLocalizations l10n, String name, double? score, Set<String> picked) {
    void change(bool isOn) =>
        setState(() => _changed = isOn ? {...picked, name} : ({...picked}..remove(name)));
    final isOn = picked.contains(name);
    return OptionRow(
      title: l10n.moodName(name),
      subtitle: score == null ? null : l10n.tagFamilyAiSure(percentOf(score)),
      onTap: () => change(!isOn),
      trailing: GlassSwitch(
        value: isOn,
        onChanged: change,
        surface: context.colors.surfaceContainer,
      ),
    );
  }
}
