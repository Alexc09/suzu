import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../widgets/bottom_sheet_frame.dart';
import '../widgets/pill_button.dart';
import 'shuffle_choice.dart';
import 'shuffle_kind_icon.dart';
import 'similarity_check.dart';

/// Where the Shuffle sheet was opened from (design 2026-12-05).
enum ShuffleSheetPlace {
  /// A list page's ▾ (or a long-press of its Shuffle button): picks how to start that list.
  listPage,

  /// Now playing, the Queue or a snackbar's "Options": changes what plays next. Offers "Off".
  playing,
}

/// What the Shuffle sheet shows. The app works these out before it opens the sheet.
@immutable
class ShuffleSheetOptions {
  const ShuffleSheetOptions({
    required this.place,
    required this.listName,
    required this.songCount,
    required this.similarity,
    this.isWholeLibrary = false,
    this.currentKind = ShuffleKind.off,
  });

  final ShuffleSheetPlace place;

  /// The list the shuffle covers, as "Playing from" names it.
  final String listName;

  /// How many songs the shuffle covers.
  final int songCount;

  /// The list holds every song: the note says "Shuffles all 646 songs".
  final bool isWholeLibrary;

  /// The kind that is on now (only from [ShuffleSheetPlace.playing]).
  final ShuffleKind currentKind;
  final SimilarityCheck similarity;

  /// The kind picked when the sheet opens: Shuffle from a page, else what is on now (Shuffle
  /// when nothing is), never a kind that can't be picked.
  ShuffleKind get firstPick {
    final kind =
        place == ShuffleSheetPlace.playing && currentKind != ShuffleKind.off
        ? currentKind
        : ShuffleKind.random;
    return kind == ShuffleKind.similarity && !similarity.isAvailable
        ? ShuffleKind.random
        : kind;
  }
}

/// Opens the Shuffle sheet. Returns the confirmed kind, or null when the sheet was closed.
Future<ShuffleKind?> showShuffleSheet(
  BuildContext context,
  ShuffleSheetOptions options,
) => showAppBottomSheet<ShuffleKind>(
  context: context,
  builder: (sheetContext) => ShuffleSheet(
    options: options,
    onConfirmed: (kind) => Navigator.of(sheetContext).pop(kind),
  ),
);

/// The Shuffle sheet (design 2026-12-05, prototype `tonal-queue.js` `sheetHTML`): radio rows
/// (Off only from [ShuffleSheetPlace.playing], Shuffle, Shuffle by similarity), a muted note
/// saying which songs are covered, then "Play" or "Done". The scope is never asked: it follows
/// the list the user is in (user decision, 2026-12-05).
class ShuffleSheet extends StatefulWidget {
  const ShuffleSheet({
    super.key,
    required this.options,
    required this.onConfirmed,
  });

  final ShuffleSheetOptions options;
  final ValueChanged<ShuffleKind> onConfirmed;

  @override
  State<ShuffleSheet> createState() => _ShuffleSheetState();
}

class _ShuffleSheetState extends State<ShuffleSheet> {
  // Only which row is picked; nothing plays until "Play" or "Done".
  late ShuffleKind _picked = widget.options.firstPick;

  void _pick(ShuffleKind kind) => setState(() => _picked = kind);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final options = widget.options;
    final isFromPage = options.place == ShuffleSheetPlace.listPage;
    return BottomSheetFrame(
      title: l10n.shuffleTitle,
      subtitle: isFromPage
          ? l10n.shuffleSheetStartList(options.listName)
          : l10n.shuffleSheetPlayingFrom(options.listName),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RadioGroup<ShuffleKind>(
            groupValue: _picked,
            onChanged: (kind) {
              if (kind != null) _pick(kind);
            },
            child: Column(
              children: [
                if (!isFromPage)
                  _KindRow(
                    kind: ShuffleKind.off,
                    title: l10n.shuffleKindOff,
                    subtitle: l10n.shuffleKindOffDetail,
                    picked: _picked,
                    onPick: _pick,
                  ),
                _KindRow(
                  kind: ShuffleKind.random,
                  title: l10n.shuffleKindRandom,
                  subtitle: l10n.shuffleKindRandomDetail,
                  picked: _picked,
                  onPick: _pick,
                ),
                _KindRow(
                  kind: ShuffleKind.similarity,
                  title: l10n.shuffleKindSimilarity,
                  subtitle: similarityDetail(l10n, options.similarity),
                  picked: _picked,
                  onPick: _pick,
                  isEnabled: options.similarity.isAvailable,
                ),
              ],
            ),
          ),
          if (_picked != ShuffleKind.off) _CoverNote(options: options),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.xl,
              AppSpacing.xl,
              0,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: PillButton(
                label: isFromPage ? l10n.play : l10n.shuffleDone,
                icon: isFromPage ? AppIcons.playArrow : AppIcons.check,
                onPressed: () => widget.onConfirmed(_picked),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The "Shuffle by similarity" row's subtitle: what it does (and how many songs are analysed so
/// far), or why it can't be picked.
String similarityDetail(AppLocalizations l10n, SimilarityCheck check) =>
    switch (check.block) {
      SimilarityBlock.aiOff => l10n.shuffleSimilarityAiOff,
      SimilarityBlock.noSongsAnalysed => l10n.shuffleSimilarityNoSongsAnalysed,
      SimilarityBlock.noneOfTheseAnalysed => l10n.shuffleSimilarityNoneInList,
      null when check.isPartial => l10n.sentencesJoined(
        l10n.shuffleKindSimilarityDetail,
        l10n.shuffleSimilarityPartial(check.analysedCount, check.songCount),
      ),
      null => l10n.shuffleKindSimilarityDetail,
    };

/// One radio row: kind icon, title and subtitle, radio on the right. A row that can't be
/// picked shows its title and icon at half strength and the reason as its subtitle.
class _KindRow extends StatelessWidget {
  const _KindRow({
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.picked,
    required this.onPick,
    this.isEnabled = true,
  });

  final ShuffleKind kind;

  /// The kind picked now.
  final ShuffleKind picked;
  final ValueChanged<ShuffleKind> onPick;
  final String title;
  final String subtitle;
  final bool isEnabled;

  static const double _minHeight = 64;
  static const double _verticalPadding = 10;

  /// The design's strength for a row that can't be picked (`.shf-opt[aria-disabled]`).
  static const double _disabledOpacity = 0.5;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isPicked = picked == kind;
    final dimmed = isEnabled ? 1.0 : _disabledOpacity;
    return MergeSemantics(
      child: InkWell(
        onTap: isEnabled ? () => onPick(kind) : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _minHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xl,
              vertical: _verticalPadding,
            ),
            child: Row(
              children: [
                Opacity(
                  opacity: dimmed,
                  child: ShuffleKindIcon(
                    kind: kind,
                    color: isPicked && kind != ShuffleKind.off
                        ? colors.primary
                        : colors.onSurfaceVariant,
                    badgeColor: colors.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Opacity(
                        opacity: dimmed,
                        child: Text(
                          title,
                          style: context.appText.rowTitle.copyWith(
                            color: colors.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: context.appText.rowSubtitle.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Radio<ShuffleKind>(value: kind, enabled: isEnabled),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The muted line under the rows: which songs the shuffle covers.
class _CoverNote extends StatelessWidget {
  const _CoverNote({required this.options});

  final ShuffleSheetOptions options;

  static const double _iconSize = 18;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final color = context.colors.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.xs,
        AppSpacing.xl,
        0,
      ),
      child: Row(
        children: [
          Icon(
            options.isWholeLibrary
                ? AppIcons.libraryMusic
                : AppIcons.queueMusic,
            size: _iconSize,
            color: color,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              options.isWholeLibrary
                  ? l10n.shuffleCoversLibrary(options.songCount)
                  : l10n.shuffleCoversList(options.songCount, options.listName),
              style: context.appText.note.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
