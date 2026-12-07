import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/format/artist_name.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/widgets/empty_state.dart';
import 'package:music_player/core/widgets/list_skeleton.dart';
import 'package:music_player/data/database/enums.dart';

import 'choice_rows.dart';
import 'family_fix.dart';
import 'family_fix_actions.dart';
import 'ai_guess_card.dart';
import 'tag_fix_wording.dart';
import 'wrong_tag_frame.dart';

/// What the user picked, with the tags the song showed just before.
typedef FamilySheetPick = ({FamilyPick pick, List<String> tagsBefore});

/// "Wrong instrument?" (design 2026-12-04) inside the Song info sheet: the AI's
/// scores for every instrument, then "No violin" for each one the song shows (the
/// tapped one first), "Add a missing one", and "None of these". Picking calls
/// [onPick]; the flow in `family_fix_flow.dart` saves it.
class WrongFamilySheet extends ConsumerWidget {
  const WrongFamilySheet({
    super.key,
    required this.songId,
    required this.onBack,
    required this.onPick,
    this.tappedTag,
  });

  final int songId;
  final VoidCallback onBack;
  final ValueChanged<FamilySheetPick> onPick;

  /// The tag chip the user tapped on Song info; null for "Wrong?".
  final String? tappedTag;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(familyFixDataProvider((songId: songId, family: TagFamily.instrument)));
    final data = state.value;
    final artist = shownArtist(data?.artist, l10n.unknownArtist);
    return WrongTagFrame(
      title: l10n.tagFamilyFixTitle(TagFamily.instrument.name),
      subtitle: data == null ? null : l10n.tagFixSongLine(data.title, artist),
      onBack: onBack,
      child: switch (state) {
        AsyncValue(:final value?) => _Body(data: value, tappedTag: tappedTag, onPick: onPick),
        AsyncError() => EmptyState(icon: AppIcons.errorIcon, title: l10n.tagFixLoadError),
        _ => const ListSkeleton(rowCount: 4),
      },
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.data, required this.tappedTag, required this.onPick});

  final FamilyFixData data;
  final ValueChanged<FamilySheetPick> onPick;
  final String? tappedTag;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final view = data.view;
    final family = view.family;
    final current = view.tags;
    void choose(FamilyPick pick) => onPick((pick: pick, tagsBefore: current));
    final missing = [
      for (final tag in view.allTagsByScore)
        if (!current.contains(tag)) tag,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _GuessBlock(data: data),
        SheetGroupLabel(l10n.tagFixPickRight),
        if (current.isNotEmpty)
          ChoiceGroup(
            children: [
              for (final tag in removableTags(current, tappedTag))
                ChoiceRow(
                  icon: AppIcons.removeCircle,
                  title: l10n.instrumentNoTag(l10n.instrumentTagNameLower(tag)),
                  subtitle: l10n.tagFamilyRemovesTag(familyTagName(l10n, family, tag)),
                  isSelected: false,
                  onTap: () => choose(RemoveFamilyTag(tag)),
                ),
            ],
          ),
        if (missing.isNotEmpty) ...[
          SheetGroupLabel(l10n.tagFamilyAddMissing),
          ChoiceGroup(
            children: [
              for (final tag in missing)
                ChoiceRow(
                  icon: AppIcons.addCircle,
                  title: familyTagName(l10n, family, tag),
                  subtitle: l10n.tagFamilyAiSure(percentOf(view.scoreByTag[tag]!)),
                  isSelected: false,
                  onTap: () => choose(AddFamilyTag(tag)),
                ),
            ],
          ),
        ],
        ChoiceGroup(
          children: [
            ChoiceRow(
              icon: AppIcons.block,
              title: l10n.tagFixNone,
              subtitle: l10n.tagFamilyNoneDetail(family.name),
              isSelected: view.isFixed && current.isEmpty,
              onTap: () => choose(const ClearFamilyTags()),
            ),
          ],
        ),
        // One note at the end (design `.why.sty-quiet`, after the list's 8).
        SheetNote(icon: AppIcons.smartphone, text: l10n.tagFixStaysInApp, top: 0),
      ],
    );
  }
}

/// "The AI guessed": every tag of the family with its percent and "Shown" /
/// "Not shown", and the rule. The "Fixed by you" mark lives on Song info's
/// row only (design).
class _GuessBlock extends StatelessWidget {
  const _GuessBlock({required this.data});

  final FamilyFixData data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final view = data.view;
    final tuning = data.tuning;
    final rule = l10n.tagFamilyInstrumentRule(
      tuning.instrumentTopRank,
      percentOf(tuning.instrumentMinScore),
    );
    return AiGuessCard(
      children: [
        AiGuessLines(
          lines: [
            for (final tag in view.allTagsByScore)
              AiGuessLine(
                name: familyTagName(l10n, view.family, tag),
                detail: view.aiTags.contains(tag) ? l10n.tagFamilyShown : l10n.tagFamilyNotShown,
                percent: l10n.tagFixPercent(percentOf(view.scoreByTag[tag]!)),
                isLow: !view.aiTags.contains(tag),
              ),
          ],
        ),
        AiGuessNote(rule),
      ],
    );
  }
}
