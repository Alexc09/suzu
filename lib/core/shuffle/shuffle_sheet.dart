import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_icons.dart';
import '../theme/app_motion.dart';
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

  /// The kind picked when the sheet opens: Shuffle from a page, else what is on now (Off when
  /// shuffle is off, so "Done" alone changes nothing), never a kind that can't be picked.
  ShuffleKind get firstPick {
    final kind = place == ShuffleSheetPlace.playing ? currentKind : ShuffleKind.random;
    return kind == ShuffleKind.similarity && !similarity.isAvailable ? ShuffleKind.random : kind;
  }
}

/// Opens the Shuffle sheet. Returns the confirmed kind, or null when the sheet was closed.
Future<ShuffleKind?> showShuffleSheet(BuildContext context, ShuffleSheetOptions options) =>
    showAppBottomSheet<ShuffleKind>(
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
  const ShuffleSheet({super.key, required this.options, required this.onConfirmed});

  final ShuffleSheetOptions options;
  final ValueChanged<ShuffleKind> onConfirmed;

  @override
  State<ShuffleSheet> createState() => _ShuffleSheetState();
}

class _ShuffleSheetState extends State<ShuffleSheet> {
  // Only which row is picked; nothing plays until "Play" or "Done".
  late ShuffleKind _picked = widget.options.firstPick;
  final _reason = _ReasonSnackBar();

  /// `.sgroup` margin (0 16 16) around the rows, and `.sheet-actions` padding (16 16 4).
  static const EdgeInsets _groupMargin = EdgeInsets.fromLTRB(
    AppSpacing.listSide,
    0,
    AppSpacing.listSide,
    AppSpacing.lg,
  );
  static const EdgeInsets _actionsPadding = EdgeInsets.fromLTRB(
    AppSpacing.lg,
    AppSpacing.lg,
    AppSpacing.lg,
    AppSpacing.xs,
  );

  /// `.srow + .srow` rule: 1 px of the outline colour at 55%.
  static const double _dividerOpacity = 0.55;

  void _pick(ShuffleKind kind) => setState(() => _picked = kind);

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final options = widget.options;
    final isFromPage = options.place == ShuffleSheetPlace.listPage;
    final similarityText = similarityDetail(l10n, options.similarity);
    final rows = [
      if (!isFromPage)
        _KindRow(
          kind: ShuffleKind.off,
          title: l10n.shuffleKindOff,
          subtitle: l10n.shuffleKindOffDetail,
          onPick: _pick,
        ),
      _KindRow(
        kind: ShuffleKind.random,
        title: l10n.shuffleKindRandom,
        subtitle: l10n.shuffleKindRandomDetail,
        onPick: _pick,
      ),
      _KindRow(
        kind: ShuffleKind.similarity,
        title: l10n.shuffleKindSimilarity,
        subtitle: similarityText,
        onPick: _pick,
        isEnabled: options.similarity.isAvailable,
        // A greyed row says why in a pop-up (design `shf-pick` on an `aria-disabled` row).
        onDisabledTap: () => _reason.show(context, similarityText),
      ),
    ];
    final divider = Divider(
      height: 1,
      thickness: 1,
      color: context.colors.outline.withValues(alpha: _dividerOpacity),
    );
    return BottomSheetFrame(
      title: l10n.shuffleTitle,
      subtitle: switch ((isFromPage, options.isWholeLibrary)) {
        (true, true) => l10n.shuffleSheetStartLibrary,
        (true, false) => l10n.shuffleSheetStartList(options.listName),
        (false, _) => l10n.shuffleSheetPlayingFrom(options.listName),
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: _groupMargin,
            child: RadioGroup<ShuffleKind>(
              groupValue: _picked,
              onChanged: (kind) {
                if (kind != null) _pick(kind);
              },
              child: Column(
                children: [
                  for (final (index, row) in rows.indexed) ...[if (index > 0) divider, row],
                ],
              ),
            ),
          ),
          if (_picked != ShuffleKind.off) _CoverNote(options: options),
          Padding(
            padding: _actionsPadding,
            child: SizedBox(
              width: double.infinity,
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

/// A pop-up shown above the sheet. The page's own snackbars sit under a modal sheet, so this one
/// gets its own messenger in an overlay layer over the sheet; it takes no touches (it has no
/// action) and goes away with the sheet.
class _ReasonSnackBar {
  OverlayEntry? _entry;
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  void show(BuildContext context, String message) {
    final messenger = _messengerKey.currentState;
    if (messenger != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(_snackBar(message));
      return;
    }
    _entry = OverlayEntry(
      builder: (_) => IgnorePointer(
        child: ScaffoldMessenger(
          key: _messengerKey,
          child: const Scaffold(backgroundColor: Colors.transparent),
        ),
      ),
    );
    Overlay.of(context, rootOverlay: true).insert(_entry!);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _messengerKey.currentState?.showSnackBar(_snackBar(message));
    });
  }

  SnackBar _snackBar(String message) =>
      SnackBar(content: Text(message), duration: AppMotion.snackbarVisible);

  void dispose() {
    _entry?.remove();
    _entry?.dispose();
    _entry = null;
  }
}

/// The "Shuffle by similarity" row's subtitle: what it does (and how many songs are analysed so
/// far), or why it can't be picked.
String similarityDetail(AppLocalizations l10n, SimilarityCheck check) => switch (check.block) {
  SimilarityBlock.aiOff => l10n.shuffleSimilarityAiOff,
  // Review R2-E10: while analysis runs, "Import saved tags" was the wrong advice.
  SimilarityBlock.noSongsAnalysed when check.isAnalysing => l10n.shuffleSimilarityAnalysing,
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
    required this.onPick,
    this.isEnabled = true,
    this.onDisabledTap,
  });

  final ShuffleKind kind;

  final ValueChanged<ShuffleKind> onPick;
  final String title;
  final String subtitle;
  final bool isEnabled;

  /// A tap on the row while it can't be picked.
  final VoidCallback? onDisabledTap;

  static const double _minHeight = 64;
  static const double _verticalPadding = 10;

  /// The design's strength for a row that can't be picked (`.shf-opt[aria-disabled]`).
  static const double _disabledOpacity = 0.5;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dimmed = isEnabled ? 1.0 : _disabledOpacity;
    return MergeSemantics(
      child: InkWell(
        onTap: isEnabled ? () => onPick(kind) : onDisabledTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _minHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: _verticalPadding,
            ),
            child: Row(
              children: [
                Opacity(
                  opacity: dimmed,
                  child: ShuffleKindIcon(
                    kind: kind,
                    // Shuffle and Shuffle by similarity are always in primary; Off is muted.
                    color: kind == ShuffleKind.off ? colors.onSurfaceVariant : colors.primary,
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
                          style: context.appText.rowTitle.copyWith(color: colors.onSurface),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: context.appText.rowSubtitle.copyWith(color: colors.onSurfaceVariant),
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
      padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xs, AppSpacing.xl, 0),
      child: Row(
        children: [
          Icon(
            options.isWholeLibrary ? AppIcons.libraryMusic : AppIcons.queueMusic,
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
