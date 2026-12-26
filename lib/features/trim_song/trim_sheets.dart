import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/duration_format.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/own_route.dart';
import '../../core/widgets/sheet_lock.dart';
import '../../platform/trim_service.dart';
import 'flex_wrap.dart';
import 'trim_parts.dart';
import 'trim_selection.dart';
import 'trim_text.dart';
import 'trim_view_model.dart';

/// The sheets' buttons (`.tr-actions`): equally wide, one under the other with large text.
class _SheetButtons extends StatelessWidget {
  const _SheetButtons({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) =>
      FlexWrap(spacing: AppSpacing.md, runSpacing: AppSpacing.md, children: children);
}

/// "Cut “Title” to 3:21?" with what is kept, the old and new length, Cancel and Cut and save.
/// Cut and save calls [onCut] and reads "Trimming…" until that ends; then the sheet closes.
class TrimConfirmSheet extends ConsumerWidget {
  const TrimConfirmSheet({super.key, required this.songId, required this.onCut});

  final int songId;
  final Future<void> Function() onCut;

  static const double _trimmingOpacity = 0.7;

  Future<void> _cut(BuildContext context) async {
    try {
      await onCut();
    } finally {
      // Also from under Now playing, which opens from the notification: a sheet left there could cut
      // the song once more.
      if (context.mounted) takeOutOwnRoute<void>(context);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final provider = trimSongViewModelProvider(songId);
    final isSaving = ref.watch(provider.select((state) => state.isSaving));
    final song = ref.watch(provider.select((state) => state.song!));
    final selection = ref.watch(provider.select((state) => state.selection!));
    String lengthOf(int ms) => formatSongDuration(Duration(milliseconds: ms));
    return SheetLock(
      isLocked: isSaving,
      child: BottomSheetFrame(
        title: l10n.trimSongConfirmTitle(song.title, lengthOf(selection.keptMs)),
        subtitle: l10n.trimSongConfirmBody,
        footer: _SheetButtons(
          children: [
            TrimButton(
              label: l10n.trimSongCancel,
              color: colors.secondaryContainer,
              textColor: colors.onSecondaryContainer,
              onPressed: isSaving ? null : () => Navigator.of(context).pop(),
            ),
            TrimButton(
              label: isSaving ? l10n.trimSongTrimming : l10n.trimSongConfirmCut,
              leading: isSaving
                  ? TrimSpinner(color: colors.onError)
                  : const Icon(AppIcons.contentCut, size: TrimButton.iconSize),
              color: colors.error,
              textColor: colors.onError,
              disabledOpacity: _trimmingOpacity,
              onPressed: isSaving ? null : () => _cut(context),
            ),
          ],
        ),
        child: Container(
          margin: const EdgeInsets.fromLTRB(
            AppSpacing.listSide,
            AppSpacing.xs,
            AppSpacing.listSide,
            0,
          ),
          decoration: BoxDecoration(color: colors.surface, borderRadius: AppRadii.cardRadius),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _InfoRow(
                icon: AppIcons.contentCut,
                label: l10n.trimSongKeeps,
                value: l10n.trimSongRange(
                  formatTrimTime(selection.startMs, l10n.localeName),
                  formatTrimTime(selection.endMs, l10n.localeName),
                ),
              ),
              Divider(height: 1, thickness: 1, color: colors.outline.withValues(alpha: 0.55)),
              _InfoRow(
                icon: AppIcons.schedule,
                label: l10n.trimSongLength,
                value: l10n.trimSongLengthChange(
                  lengthOf(selection.durationMs),
                  lengthOf(selection.keptMs),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One row of the confirm sheet's card (`.irow`).
class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  static const double _iconSize = 22;
  static const double _gap = 14;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(icon, size: _iconSize, color: colors.onSurfaceVariant),
            ),
            const SizedBox(width: _gap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall!.copyWith(color: colors.onSurfaceVariant),
                  ),
                  Text(value, style: TrimText.infoValue.copyWith(color: colors.onSurface)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Couldn’t trim “Title”." with the reason and OK.
class TrimFailedSheet extends StatelessWidget {
  const TrimFailedSheet({super.key, required this.title, required this.problem, this.rescuedPath});

  final String title;
  final TrimProblem problem;

  /// Where the old song is after [TrimProblem.restoreFailed].
  final String? rescuedPath;

  static const double _iconSize = 28;
  static const double _textSide = 24;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final icon = switch (problem) {
      TrimProblem.notEnoughSpace => AppIcons.discFull,
      TrimProblem.restoreFailed ||
      TrimProblem.brokenEarlier ||
      TrimProblem.androidTooOld => AppIcons.errorIcon,
      // "The file wasn’t changed." gives no reason, so a warning sign would stand for nothing.
      _ => null,
    };
    // The design has the icon above the title; the shared sheet frame has no place for one there.
    return BottomSheetFrame(
      title: l10n.trimSongFailed(title),
      subtitle: switch (problem) {
        TrimProblem.notEnoughSpace => l10n.trimSongNoSpace,
        TrimProblem.restoreFailed => switch (rescuedPath) {
          null => l10n.trimSongRestoreKept,
          final path => l10n.trimSongRestoreFailed(path),
        },
        TrimProblem.brokenEarlier => l10n.trimSongBrokenEarlier,
        TrimProblem.androidTooOld => l10n.trimSongAndroidTooOld,
        _ => l10n.trimSongFileUnchanged,
      },
      footer: _SheetButtons(
        children: [
          TrimButton(
            label: l10n.trimSongOk,
            color: colors.secondaryContainer,
            textColor: colors.onSecondaryContainer,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      child: icon == null
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: _textSide),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Icon(icon, size: _iconSize, color: colors.error),
              ),
            ),
    );
  }
}
