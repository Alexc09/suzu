import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/format/artist_name.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/l10n/key_name.dart';
import 'package:music_player/core/l10n/genre_name.dart';
import 'package:music_player/core/l10n/language_name.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/widgets/empty_state.dart';
import 'package:music_player/core/widgets/list_skeleton.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/logic/long_mix.dart' show tempoKeyMiddleMinutes;

import 'choice_rows.dart';
import 'ai_guess_card.dart';
import 'tag_fix.dart';
import 'tag_fix_wording.dart';
import 'wrong_tag_frame.dart';
import 'wrong_tag_data.dart';
import 'wrong_tag_pickers.dart';

/// What the user picked in "Wrong tag?", with the song's tags as
/// they were just before.
typedef WrongTagPick = ({TagChoice choice, WrongTagData before});

/// "Wrong tag?" (spec §4.12) for one AI tag of one song. Shows the AI's
/// guess and the answers inside the Song info sheet; picking one calls [onPick]
/// (the flow in `tag_fix_flow.dart` saves it), and the back arrow [onBack].
class WrongTagSheet extends ConsumerWidget {
  const WrongTagSheet({
    super.key,
    required this.songId,
    required this.field,
    required this.onBack,
    required this.onPick,
  });

  final int songId;
  final LabelField field;
  final VoidCallback onBack;
  final ValueChanged<WrongTagPick> onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(wrongTagDataProvider(songId));
    final data = state.value;
    final artist = shownArtist(data?.artist, l10n.unknownArtist);
    return WrongTagFrame(
      title: l10n.tagFixTitle(field.name),
      subtitle: data == null ? null : l10n.tagFixSongLine(data.title, artist),
      onBack: onBack,
      child: switch (state) {
        AsyncValue(:final value?) => _Body(data: value, field: field, onPick: onPick),
        AsyncError() => EmptyState(icon: AppIcons.errorIcon, title: l10n.tagFixLoadError),
        _ => const ListSkeleton(rowCount: 4),
      },
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.data, required this.field, required this.onPick});

  final WrongTagData data;
  final LabelField field;
  final ValueChanged<WrongTagPick> onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void choose(TagChoice choice) => onPick((choice: choice, before: data));
    final current = data.choiceFor(field);
    final none = _noneChoice(field);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _GuessBlock(data: data, field: field),
        SheetGroupLabel(l10n.tagFixPickRight),
        WrongTagPicker(data: data, field: field, onChoose: choose),
        // "Mix or one piece?" has no "None of these" (design §1k).
        if (none != null)
          ChoiceGroup(
            children: [
              ChoiceRow(
                icon: AppIcons.block,
                title: l10n.tagFixNone,
                subtitle: l10n.tagFixNoneDetail(field.name),
                isSelected: current == none,
                onTap: () => choose(none),
              ),
            ],
          ),
        // One note at the end (design `.why.sty-quiet`, after the list's 8).
        SheetNote(icon: AppIcons.smartphone, text: l10n.tagFixStaysInApp, top: 0),
      ],
    );
  }
}

/// "None of these / don't tag" for [field]; null when the sheet has none.
TagChoice? _noneChoice(LabelField field) => switch (field) {
  LabelField.style => const StyleChoice(null),
  LabelField.language => const LanguageChoice(null),
  LabelField.vocals => const VoiceChoice(hasSinging: null),
  LabelField.bpm => const TempoChoice(null),
  LabelField.key => const KeyChoice(null),
  LabelField.longFile => null,
};

/// "The AI guessed" (spec §4.12). The "Fixed by you" mark, "AI said" and
/// Undo live on Song info's rows only (design).
class _GuessBlock extends StatelessWidget {
  const _GuessBlock({required this.data, required this.field});

  final WrongTagData data;
  final LabelField field;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isAppGuess = field == LabelField.longFile;
    return AiGuessCard(
      title: isAppGuess ? l10n.tagFixAppGuessed : null,
      // A rule guessed, not the AI (design §1k): the Long file row's own icon, not the sparkle.
      icon: isAppGuess
          ? (data.longFileGuess.isMix ? AppIcons.queueMusic : AppIcons.audioFile)
          : null,
      children: _guess(l10n),
    );
  }

  List<Widget> _guess(AppLocalizations l10n) {
    switch (field) {
      case LabelField.style:
        final minScore = data.labelTuning.styleMinScore;
        return [
          AiGuessLines(
            lines: [
              for (final guess in data.styleGuesses)
                AiGuessLine(
                  name: shownStyleName(guess.label),
                  detail: switch (styleGroupName(guess.label)) {
                    final group? => genreName(l10n, group),
                    null => null,
                  },
                  percent: l10n.tagFixPercent(percentOf(guess.score)),
                  isLow: guess.score < minScore,
                ),
            ],
          ),
          AiGuessNote(l10n.tagFixStyleGuessNote(percentOf(minScore))),
        ];
      case LabelField.language:
        final code = data.aiLanguageCode;
        final probability = data.aiLanguageProbability;
        if (!data.aiHasVocals) return [AiGuessValue(l10n.tagFixNoSinging)];
        if (code == null || probability == null) {
          return [AiGuessValue(l10n.tagFixUnknown)];
        }
        final isShown = probability >= data.labelTuning.languageMinConfidence;
        return [
          AiGuessValue(languageName(code, l10n)),
          AiGuessNote(
            isShown
                ? l10n.tagFixLanguageSure(percentOf(probability))
                : l10n.tagFixLanguageTooUnsure(percentOf(probability)),
          ),
        ];
      case LabelField.longFile:
        final guess = data.longFileGuess;
        final word = guess.mixWord;
        return [
          AiGuessValue(aiGuessText(l10n, data, field)),
          AiGuessNote(
            guess.isMix && word != null
                ? l10n.tagFixLongMixNote(data.longMixMinutes, word)
                : l10n.tagFixLongOnePieceNote(data.longMixMinutes),
          ),
        ];
      case LabelField.bpm || LabelField.key when data.longFile.isMix:
        // A mix: the AI's tempo or key is of one part only (design §1k).
        final bpm = data.aiBpm;
        final key = data.aiMusicalKey;
        return [
          AiGuessValue(l10n.tagFixMixGuess),
          if (field == LabelField.bpm && bpm != null)
            AiGuessNote(l10n.tagFixMixHeardTempo(tempoKeyMiddleMinutes, bpm.round()))
          else if (field == LabelField.key && key != null)
            AiGuessNote(l10n.tagFixMixHeardKey(tempoKeyMiddleMinutes, keyText(l10n, key))),
        ];
      case LabelField.vocals || LabelField.bpm || LabelField.key:
        return [AiGuessValue(aiGuessText(l10n, data, field))];
    }
  }
}
