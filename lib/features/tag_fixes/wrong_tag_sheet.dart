import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/l10n/language_name.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/empty_state.dart';
import 'package:music_player/core/widgets/list_skeleton.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/logic/labels.dart';

import 'choice_rows.dart';
import 'fixed_by_you_mark.dart';
import 'tag_fix.dart';
import 'tag_fix_wording.dart';
import 'wrong_tag_data.dart';
import 'wrong_tag_pickers.dart';

/// What the user picked in a "Wrong tag?" sheet, with the song's tags as
/// they were just before.
typedef WrongTagPick = ({TagChoice choice, WrongTagData before});

/// "Wrong tag?" (spec §4.12) for one AI tag of one song. Shows the AI's
/// guess and the answers; picking one closes the sheet with a [WrongTagPick]
/// (the flow in `tag_fix_flow.dart` saves it). The back arrow returns to
/// Song info.
class WrongTagSheet extends ConsumerWidget {
  const WrongTagSheet({
    super.key,
    required this.songId,
    required this.field,
    required this.onBackToAiGuess,
  });

  final int songId;
  final LabelField field;

  /// "Undo" on the "Fixed by you" mark.
  final VoidCallback onBackToAiGuess;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(wrongTagDataProvider(songId));
    final data = state.value;
    final artist = data == null || data.artist.trim().isEmpty
        ? l10n.unknownArtist
        : data.artist;
    return _WrongTagFrame(
      title: l10n.tagFixTitle(field.name),
      subtitle: data == null ? null : l10n.tagFixSongLine(data.title, artist),
      child: switch (state) {
        AsyncValue(:final value?) => _Body(
          data: value,
          field: field,
          onBackToAiGuess: onBackToAiGuess,
        ),
        AsyncError() => EmptyState(
          icon: AppIcons.errorIcon,
          title: l10n.tagFixLoadError,
        ),
        _ => const ListSkeleton(rowCount: 4),
      },
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.data,
    required this.field,
    required this.onBackToAiGuess,
  });

  final WrongTagData data;
  final LabelField field;
  final VoidCallback onBackToAiGuess;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void choose(TagChoice choice) =>
        Navigator.of(context).pop<WrongTagPick>((choice: choice, before: data));
    final current = data.choiceFor(field);
    final none = _noneChoice(field);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _GuessBlock(data: data, field: field, onBackToAiGuess: onBackToAiGuess),
        SheetGroupLabel(l10n.tagFixPickRight),
        WrongTagPicker(data: data, field: field, onChoose: choose),
        const SizedBox(height: AppSpacing.md),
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
        SheetNote(icon: AppIcons.info, text: l10n.tagFixGuessedOnPhone),
        SheetNote(icon: AppIcons.smartphone, text: l10n.tagFixStaysInApp),
      ],
    );
  }
}

/// "None of these / don't tag" for [field].
TagChoice _noneChoice(LabelField field) => switch (field) {
  LabelField.style => const StyleChoice(null),
  LabelField.language => const LanguageChoice(null),
  LabelField.vocals => const VoiceChoice(hasSinging: null),
  LabelField.mood => const MoodChoice(null),
  LabelField.bpm => const TempoChoice(null),
  LabelField.key => const KeyChoice(null),
};

/// "The AI guessed" (spec §4.12), with the "Fixed by you" mark once fixed.
class _GuessBlock extends StatelessWidget {
  const _GuessBlock({
    required this.data,
    required this.field,
    required this.onBackToAiGuess,
  });

  final WrongTagData data;
  final LabelField field;
  final VoidCallback onBackToAiGuess;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final note = context.appText.note.copyWith(color: colors.onSurfaceVariant);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
      child: Material(
        color: colors.surface,
        borderRadius: AppRadii.cardRadius,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(AppIcons.autoAwesome, color: colors.primary),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.tagFixAiGuessed, style: note),
                    const SizedBox(height: AppSpacing.xs),
                    ..._guess(context, l10n),
                    if (data.isFixed(field)) ...[
                      const SizedBox(height: AppSpacing.sm),
                      FixedByYouMark(
                        aiSaid: aiGuessText(l10n, data, field),
                        onUndo: onBackToAiGuess,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _guess(BuildContext context, AppLocalizations l10n) {
    final colors = context.colors;
    final value = Theme.of(
      context,
    ).textTheme.titleSmall?.copyWith(color: colors.onSurface);
    final note = context.appText.note.copyWith(color: colors.onSurfaceVariant);
    Widget bold(String text) => Text(text, style: value);
    switch (field) {
      case LabelField.style:
        final minScore = data.labelTuning.styleMinScore;
        return [
          for (final guess in data.styleGuesses)
            _StyleGuessLine(guess: guess, isLow: guess.score < minScore),
          const SizedBox(height: AppSpacing.xs),
          Text(l10n.tagFixStyleGuessNote(percentOf(minScore)), style: note),
        ];
      case LabelField.language:
        final code = data.aiLanguageCode;
        final probability = data.aiLanguageProbability;
        if (!data.aiHasVocals) return [bold(l10n.tagFixNoSinging)];
        if (code == null || probability == null) {
          return [bold(l10n.tagFixUnknown)];
        }
        final isShown = probability >= data.labelTuning.languageMinConfidence;
        return [
          bold(languageName(code, l10n)),
          Text(
            isShown
                ? l10n.tagFixLanguageSure(percentOf(probability))
                : l10n.tagFixLanguageTooUnsure(percentOf(probability)),
            style: note,
          ),
        ];
      case LabelField.vocals ||
          LabelField.mood ||
          LabelField.bpm ||
          LabelField.key:
        return [bold(aiGuessText(l10n, data, field))];
    }
  }
}

/// "K-pop  Pop  76%"; guesses under the counting minimum are greyed.
class _StyleGuessLine extends StatelessWidget {
  const _StyleGuessLine({required this.guess, required this.isLow});

  final StyleGuess guess;
  final bool isLow;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final main = isLow ? colors.onSurfaceVariant : colors.onSurface;
    final group = styleGroupOf(guess.label);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs / 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Wrap(
              spacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                Text(
                  shortStyleName(guess.label),
                  style: (isLow ? textTheme.bodyMedium : textTheme.titleSmall)
                      ?.copyWith(color: main),
                ),
                if (group != null)
                  Text(
                    group,
                    style: context.appText.note.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          Text(
            l10n.tagFixPercent(percentOf(guess.score)),
            style: textTheme.bodyMedium?.copyWith(color: main),
          ),
        ],
      ),
    );
  }
}

/// The sheet's inside (spec §2 "Bottom sheet") with a back arrow before the
/// title. `BottomSheetFrame` has no leading slot yet (screen report), so the
/// handle and head are drawn here with the same sizes.
class _WrongTagFrame extends StatelessWidget {
  const _WrongTagFrame({
    required this.title,
    required this.child,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  static const double _handleAreaHeight = 36;
  static const double _handleWidth = 32;
  static const double _handleHeight = 4;
  static const double _handleOpacity = 0.6;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            label: l10n.sheetDragHandle,
            child: SizedBox(
              height: _handleAreaHeight,
              child: Center(
                child: Container(
                  width: _handleWidth,
                  height: _handleHeight,
                  decoration: BoxDecoration(
                    color: colors.onSurfaceVariant.withValues(
                      alpha: _handleOpacity,
                    ),
                    borderRadius: BorderRadius.circular(_handleHeight),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              0,
              AppSpacing.xl,
              AppSpacing.md,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  tooltip: l10n.tagFixBackToSongInfo,
                  icon: const Icon(AppIcons.arrowBack),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          title,
                          style: textTheme.headlineSmall?.copyWith(
                            color: colors.onSurface,
                          ),
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.appText.note.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                bottom: AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
              ),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}
