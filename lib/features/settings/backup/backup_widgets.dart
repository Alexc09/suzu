import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/chords_icon.dart';
import '../../../core/widgets/whole_words.dart';

/// The counts of a backup ("What a backup holds", "What came back"; design `contentsHTML`): an
/// info card (`.info.stg-contents`, tonal-settings.css:42-45): margin 0 16 8, `surfaceContainer`
/// on a page and the page colour in a sheet ([isInSheet]), rows split by 55% dividers.
class BackupContentsList extends StatelessWidget {
  const BackupContentsList({
    super.key,
    required this.playlists,
    required this.favourites,
    required this.ratings,
    required this.tagFixes,
    this.ownSounds,
    this.ownProgressions,
    this.notes,
    this.analysis,
    this.chords,
    this.hasSettings = true,
    this.isInSheet = false,
  });

  final int playlists;
  final int favourites;
  final int ratings;
  final int tagFixes;

  /// Your sounds of "EQ & FX"; null hides the row (a backup from before them).
  final int? ownSounds;

  /// The user's own chord progressions; null hides the row (a backup from before them: a restore
  /// leaves the ones on the phone).
  final int? ownProgressions;

  /// Notes on songs; null hides the row (a backup from before them: a restore leaves the ones on
  /// the phone).
  final int? notes;

  /// The Song analysis row's value and the small line under it; null hides the row (a backup
  /// without AI results). Last, because a restore replaces the rows above it and only adds this one.
  final ({String value, String? note})? analysis;

  /// The Chords row, after Song analysis and with the same rules: a restore only adds chords.
  final ({String value, String? note})? chords;
  final bool hasSettings;
  final bool isInSheet;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BackupCountCard(
      isInSheet: isInSheet,
      rows: [
        BackupCountRow(
          icon: AppIcons.queueMusic,
          label: l10n.backupHoldsPlaylists,
          value: '$playlists',
        ),
        BackupCountRow(
          icon: AppIcons.favorite,
          label: l10n.backupHoldsFavourites,
          value: '$favourites',
        ),
        BackupCountRow(icon: AppIcons.star, label: l10n.backupHoldsRatings, value: '$ratings'),
        BackupCountRow(
          icon: AppIcons.editNote,
          label: l10n.backupHoldsTagFixes,
          value: '$tagFixes',
        ),
        if (hasSettings)
          BackupCountRow(
            icon: AppIcons.tune,
            label: l10n.backupHoldsSettings,
            value: l10n.backupHoldsAll,
          ),
        if (ownSounds case final ownSounds?)
          BackupCountRow(
            icon: AppIcons.bookmark,
            label: l10n.backupHoldsSounds,
            value: l10n.backupSoundsCount(ownSounds),
            note: l10n.backupHoldsSoundsNote,
          ),
        if (ownProgressions case final ownProgressions?)
          BackupCountRow(
            icon: AppIcons.repeat,
            label: l10n.backupHoldsProgressions,
            value: l10n.backupProgressionsCount(ownProgressions),
          ),
        if (notes case final notes?)
          BackupCountRow(
            icon: AppIcons.stickyNote2,
            label: l10n.backupHoldsNotes,
            value: l10n.backupNotesCount(notes),
          ),
        if (analysis case (:final value, :final note))
          BackupCountRow(
            icon: AppIcons.autoAwesome,
            label: l10n.backupHoldsAnalysis,
            value: value,
            note: note,
          ),
        if (chords case (:final value, :final note))
          BackupCountRow(
            iconWidget: const ChordsIcon(),
            label: l10n.backupHoldsChords,
            value: value,
            note: note,
          ),
      ],
    );
  }
}

/// The rounded card around [BackupCountRow]s, with dividers between them.
class BackupCountCard extends StatelessWidget {
  const BackupCountCard({super.key, required this.rows, this.isInSheet = false});

  final List<Widget> rows;
  final bool isInSheet;

  static const double _dividerOpacity = 0.55;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final divider = Divider(
      height: 1,
      thickness: 1,
      color: colors.outlineVariant.withValues(alpha: _dividerOpacity),
    );
    return Container(
      margin: const EdgeInsets.fromLTRB(AppSpacing.listSide, 0, AppSpacing.listSide, AppSpacing.sm),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: isInSheet ? colors.surface : colors.surfaceContainer,
        borderRadius: AppRadii.cardRadius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, row) in rows.indexed) ...[if (index > 0) divider, row],
        ],
      ),
    );
  }
}

/// One count (design `.stg-contents .irow`): padding 10 16, centred, gap 14, a 22 dp icon, the
/// label 500 15/21 and the number 650 15/1 in tabular figures. The number goes below the label when
/// there is no room beside it (large text). [note] is a small line under both.
class BackupCountRow extends StatelessWidget {
  const BackupCountRow({
    super.key,
    this.icon,
    this.iconWidget,
    required this.label,
    required this.value,
    this.note,
  }) : assert((icon == null) != (iconWidget == null), 'Give icon or iconWidget');

  final IconData? icon;

  /// A drawn icon in place of [icon], such as the player's Chords icon.
  final Widget? iconWidget;
  final String label;
  final String value;
  final String? note;

  static const double _iconSize = 22;
  static const double _gap = 14;
  static const double _vertical = 10;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final rowTitle = context.appText.rowTitle;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: _vertical),
        child: Row(
          children: [
            IconTheme.merge(
              data: IconThemeData(size: _iconSize, color: colors.onSurfaceVariant),
              child: iconWidget ?? Icon(icon),
            ),
            const SizedBox(width: _gap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      WholeWords(
                        child: Text(
                          label,
                          style: rowTitle.copyWith(color: colors.onSurface, height: 21 / 15),
                        ),
                      ),
                      WholeWords(
                        child: Text(
                          value,
                          style: rowTitle.copyWith(
                            color: colors.onSurface,
                            fontWeight: AppFontWeights.semiBoldPlus,
                            height: 1,
                            fontFeatures: AppFonts.tabularFigures,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (note case final note?)
                    WholeWords(
                      child: Text(
                        note,
                        style: context.appText.note.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A note with an info icon ("Your music files are not copied…"; design `.stg-note`,
/// tonal-settings.css:46-47): margin 4 24 0, gap 10, an 18 dp icon centred on 13/18 text.
class BackupNote extends StatelessWidget {
  const BackupNote(this.text, {super.key});

  final String text;

  static const double _iconSize = 18;
  static const double _gap = 10;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xs, AppSpacing.xl, 0),
      child: Row(
        children: [
          Icon(AppIcons.info, size: _iconSize, color: colors.onSurfaceVariant),
          const SizedBox(width: _gap),
          Expanded(
            // A part of its own, so that the screen reader reads it here, not with what is above.
            child: Semantics(
              container: true,
              child: WholeWords(
                child: Text(
                  text,
                  style: context.appText.note.copyWith(color: colors.onSurfaceVariant),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// How a [BackupCard] is drawn.
enum BackupCardStyle {
  /// Design `.stg-card` (tonal-settings.css:12-20): margin 4 16 16, padding 18 20, a 28 dp icon,
  /// title 650 15/20, text 13/18 6 below, buttons 12 below.
  status,

  /// Design `.stg-card.stg-err` (tonal-settings.css, tonal-settings-more.css): margin 4 16 16, padding 16 16 18, a 24 dp
  /// icon, title Figtree 650 16/22, text 14/20 4 below, buttons 14 below.
  alert,

  /// Design `.stg-nochange` in a sheet (tonal-settings-more.css:19-20): the status card on the
  /// page colour, margin 4 16 0.
  inSheet,
}

/// A tinted card with an icon, a title, a body and optional buttons (status, failed, "Nothing
/// was changed").
class BackupCard extends StatelessWidget {
  const BackupCard({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    required this.background,
    required this.foreground,
    this.iconColor,
    this.bodyColor,
    this.actions = const [],
    this.style = BackupCardStyle.status,
    this.isIconFilled = false,
    this.progress,
  });

  final IconData icon;
  final String title;
  final String body;
  final Color background;
  final Color foreground;

  /// The icon's colour when it differs from [foreground] (design: `primary` on plain cards).
  final Color? iconColor;

  /// The body's colour when it differs from [foreground] (design: muted on plain cards).
  final Color? bodyColor;
  final List<Widget> actions;
  final BackupCardStyle style;
  final bool isIconFilled;

  /// 0 to 1: a bar under [body], whose numbers then keep their width.
  final double? progress;

  static const double _barHeight = 6;
  static const double _gap = 14;
  static const double _iconTop = 1;

  @override
  Widget build(BuildContext context) {
    final isAlert = style == BackupCardStyle.alert;
    final rowTitle = context.appText.rowTitle;
    final titleStyle = isAlert
        ? context.appText.statsCardTitle.copyWith(color: foreground)
        : rowTitle.copyWith(color: foreground, fontWeight: AppFontWeights.semiBoldPlus);
    final bodyStyle = isAlert
        ? Theme.of(context).textTheme.bodyMedium?.copyWith(color: bodyColor ?? foreground)
        : context.appText.note.copyWith(color: bodyColor ?? foreground);
    return Semantics(
      liveRegion: isAlert,
      child: Container(
        margin: switch (style) {
          BackupCardStyle.status => const EdgeInsets.fromLTRB(16, 4, 16, 16),
          BackupCardStyle.alert => const EdgeInsets.fromLTRB(16, 4, 16, 16),
          BackupCardStyle.inSheet => const EdgeInsets.fromLTRB(16, 4, 16, 0),
        },
        padding: isAlert
            ? const EdgeInsets.fromLTRB(16, 16, 16, 18)
            : const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(color: background, borderRadius: AppRadii.cardRadius),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: _iconTop),
              child: Icon(
                icon,
                size: isAlert ? 24 : 28,
                fill: isIconFilled ? 1 : 0,
                color: iconColor ?? foreground,
              ),
            ),
            const SizedBox(width: _gap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WholeWords(child: Text(title, style: titleStyle)),
                  SizedBox(height: isAlert ? AppSpacing.xs : 6),
                  WholeWords(
                    child: Text(
                      body,
                      style: progress == null
                          ? bodyStyle
                          : bodyStyle?.copyWith(fontFeatures: AppFonts.tabularFigures),
                    ),
                  ),
                  if (progress case final progress?) ...[
                    const SizedBox(height: AppSpacing.md),
                    // [body] says how far it is.
                    ExcludeSemantics(
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: _barHeight,
                        borderRadius: BorderRadius.circular(_barHeight / 2),
                      ),
                    ),
                  ],
                  if (actions.isNotEmpty) ...[
                    SizedBox(height: isAlert ? 14 : AppSpacing.md),
                    // Design `.stg-card .pill-btn { background: var(--bg) }`.
                    OutlinedButtonTheme(
                      data: OutlinedButtonThemeData(
                        style: (OutlinedButtonTheme.of(context).style ?? const ButtonStyle())
                            .copyWith(
                              backgroundColor: WidgetStatePropertyAll(context.colors.surface),
                            ),
                      ),
                      child: Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: actions,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A group header like SettingsGroup's (design `.sgroup-h`, tonal-app.css:271): 650 13/1
/// `primary`, padding 12 20 8. For lists that are not settings rows.
class BackupHeader extends StatelessWidget {
  const BackupHeader(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.textSide,
        AppSpacing.md,
        AppSpacing.textSide,
        AppSpacing.sm,
      ),
      child: Text(
        text,
        style: context.appText.groupLabel.copyWith(color: context.colors.primary, height: 1),
      ),
    ),
  );
}
