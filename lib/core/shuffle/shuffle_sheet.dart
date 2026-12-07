import 'package:flutter/material.dart';

import '../widgets/option_rows.dart';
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
    OptionRadioRow<ShuffleKind> kindRow(
      ShuffleKind kind, {
      required String title,
      required String subtitle,
      bool isEnabled = true,
      VoidCallback? onDisabledTap,
    }) => OptionRadioRow(
      value: kind,
      isPicked: kind == _picked,
      tileChild: ShuffleKindIcon(kind: kind, isInTile: true),
      title: title,
      subtitle: subtitle,
      onPicked: isEnabled ? _pick : null,
      onDisabledTap: onDisabledTap,
    );
    final rows = [
      if (!isFromPage)
        kindRow(ShuffleKind.off,
          title: l10n.shuffleKindOff,
          subtitle: l10n.shuffleKindOffDetail,
        ),
      kindRow(ShuffleKind.random,
        title: l10n.shuffleKindRandom,
        subtitle: l10n.shuffleKindRandomDetail,
      ),
      kindRow(ShuffleKind.similarity,
        title: l10n.shuffleKindSimilarity,
        subtitle: similarityText,
        isEnabled: options.similarity.isAvailable,
        // A greyed row says why in a pop-up (design `shf-pick` on an `aria-disabled` row).
        onDisabledTap: () => _reason.show(context, similarityText),
      ),
    ];
    return BottomSheetFrame(
      footer: SheetActions(
        children: [
          PillButton(
            label: isFromPage ? l10n.play : l10n.shuffleDone,
            icon: isFromPage ? AppIcons.playArrow : AppIcons.check,
            onPressed: () => widget.onConfirmed(_picked),
          ),
        ],
      ),
      title: l10n.shuffleTitle,
      subtitle: switch ((isFromPage, options.isWholeLibrary)) {
        (true, true) => l10n.shuffleSheetStartLibrary,
        (true, false) => l10n.shuffleSheetStartList(options.listName),
        (false, _) => l10n.shuffleSheetPlayingFrom(options.listName),
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RadioGroup<ShuffleKind>(
              groupValue: _picked,
              onChanged: (kind) {
                if (kind != null) _pick(kind);
              },
              child: OptionList(children: rows),
          ),
          if (_picked != ShuffleKind.off) _CoverNote(options: options),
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
