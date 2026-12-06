import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';

/// The counts of a backup ("What a backup holds", "What came back"; design `contentsHTML`).
class BackupContentsList extends StatelessWidget {
  const BackupContentsList({
    super.key,
    required this.playlists,
    required this.favourites,
    required this.ratings,
    required this.tagFixes,
    this.hasSettings = true,
  });

  final int playlists;
  final int favourites;
  final int ratings;
  final int tagFixes;
  final bool hasSettings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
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
        BackupCountRow(icon: AppIcons.edit, label: l10n.backupHoldsTagFixes, value: '$tagFixes'),
        if (hasSettings)
          BackupCountRow(
            icon: AppIcons.tune,
            label: l10n.backupHoldsSettings,
            value: l10n.backupHoldsAll,
          ),
      ],
    );
  }
}

class BackupCountRow extends StatelessWidget {
  const BackupCountRow({super.key, required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.sm),
        child: Row(
          children: [
            Icon(icon, color: colors.onSurfaceVariant),
            const SizedBox(width: AppSpacing.lg),
            Expanded(child: Text(label, style: textTheme.bodyLarge)),
            Text(value, style: textTheme.titleMedium),
          ],
        ),
      ),
    );
  }
}

/// A note with an info icon ("Your music files are not copied…").
class BackupNote extends StatelessWidget {
  const BackupNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.sm,
        AppSpacing.xl,
        AppSpacing.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(AppIcons.info, size: 18, color: colors.onSurfaceVariant),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(text, style: context.appText.note.copyWith(color: colors.onSurfaceVariant)),
          ),
        ],
      ),
    );
  }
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
    this.actions = const [],
    this.isAlert = false,
  });

  final IconData icon;
  final String title;
  final String body;
  final Color background;
  final Color foreground;
  final List<Widget> actions;

  /// Announced at once by screen readers (the failed card).
  final bool isAlert;

  static const double _iconSize = 28;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      liveRegion: isAlert,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(color: background, borderRadius: AppRadii.cardRadius),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: _iconSize, fill: 1, color: foreground),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: textTheme.titleMedium?.copyWith(color: foreground)),
                  const SizedBox(height: AppSpacing.xs),
                  Text(body, style: context.appText.note.copyWith(color: foreground)),
                  if (actions.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: actions),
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

/// A group header like SettingsGroup's, for lists that are not settings rows.
class BackupHeader extends StatelessWidget {
  const BackupHeader(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xs,
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(color: context.colors.primary),
      ),
    ),
  );
}
