import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/list_skeleton.dart';
import '../../core/widgets/page_bar.dart';
import '../../core/widgets/pill_button.dart';
import 'trim_flow.dart';
import 'trim_selection.dart';
import 'trim_view_model.dart';
import 'trim_waveform.dart';

/// Save in the top bar, as the tag editor's (`.te-save`: 44 high).
const double _saveButtonHeight = 44;

/// "Trim song" (no design yet; the tag editor's bar, Save pill and spacing): the song, the
/// waveform with its two handles, Start / End / New length with fine-adjust buttons, and the two
/// preview buttons. Save asks first, then cuts the file in place.
class TrimSongPage extends ConsumerWidget {
  const TrimSongPage({super.key, required this.songId});

  final int songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(trimSongViewModelProvider(songId));
    return Scaffold(
      appBar: PageBar(
        title: l10n.trimSongTitle,
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
            child: PillButton(
              label: l10n.trimSongSave,
              isSmall: true,
              height: _saveButtonHeight,
              onPressed: state.canSave ? () => confirmAndTrim(context, songId) : null,
            ),
          ),
        ],
      ),
      body: state.isLoading
          ? const ListSkeleton()
          : ListView(
              padding: EdgeInsets.only(
                bottom: MediaQuery.paddingOf(context).bottom + AppSizes.scrollEndGap,
              ),
              children: [
                _Head(state: state),
                if (state.isSaving) const LinearProgressIndicator(),
                ..._body(context, ref, state),
              ],
            ),
    );
  }

  List<Widget> _body(BuildContext context, WidgetRef ref, TrimSongState state) {
    final l10n = AppLocalizations.of(context);
    final info = state.info;
    final selection = state.selection;
    if (info != null && !info.isSupported) {
      return [_Note(l10n.trimSongUnsupported(info.fileType.toUpperCase()))];
    }
    if (state.hasPeaksFailed || info == null || selection == null) {
      return [_Note(l10n.trimSongWaveformFailed)];
    }
    final viewModel = ref.read(trimSongViewModelProvider(songId).notifier);
    final peaks = state.peaks;
    return [
      _Note(l10n.trimSongHint),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.md),
        child: peaks == null
            ? SizedBox(
                height: trimWaveformHeight,
                child: Center(
                  child: Text(
                    l10n.trimSongReading,
                    style: context.appText.note.copyWith(color: context.colors.onSurfaceVariant),
                  ),
                ),
              )
            : TrimWaveform(
                peaks: peaks,
                selection: selection,
                isEnabled: !state.isSaving,
                onStartChanged: viewModel.setStart,
                onEndChanged: viewModel.setEnd,
              ),
      ),
      _TimeRow(
        label: l10n.trimSongStart,
        timeMs: selection.startMs,
        isEnabled: !state.isSaving,
        onNudge: viewModel.nudgeStart,
      ),
      _TimeRow(
        label: l10n.trimSongEnd,
        timeMs: selection.endMs,
        isEnabled: !state.isSaving,
        onNudge: viewModel.nudgeEnd,
      ),
      _TimeRow(label: l10n.trimSongNewLength, timeMs: selection.keptMs),
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.listSide,
          AppSpacing.lg,
          AppSpacing.listSide,
          0,
        ),
        child: Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            _PreviewButton(
              label: l10n.trimSongPlayFromStart,
              isPlaying: state.preview == TrimPreviewKind.fromStart,
              onPressed: state.isSaving
                  ? null
                  : () => viewModel.togglePreview(TrimPreviewKind.fromStart),
            ),
            _PreviewButton(
              label: l10n.trimSongPlayLast(trimPreviewLastSeconds),
              isPlaying: state.preview == TrimPreviewKind.last,
              onPressed: state.isSaving
                  ? null
                  : () => viewModel.togglePreview(TrimPreviewKind.last),
            ),
          ],
        ),
      ),
    ];
  }
}

/// The song's title and artist.
class _Head extends StatelessWidget {
  const _Head({required this.state});

  final TrimSongState state;

  @override
  Widget build(BuildContext context) {
    final song = state.song;
    if (song == null) return const SizedBox.shrink();
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.textSide,
        AppSpacing.xs,
        AppSpacing.textSide,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(song.title, style: context.appText.rowTitle.copyWith(color: colors.onSurface)),
          if (song.artist.isNotEmpty)
            Text(song.artist, style: context.appText.note.copyWith(color: colors.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpacing.textSide, AppSpacing.sm, AppSpacing.textSide, 0),
    child: Text(text, style: context.appText.note.copyWith(color: context.colors.onSurfaceVariant)),
  );
}

/// "Start  0:01.5", with −1 s, −0.1 s, +0.1 s and +1 s on the line below (none for New length).
class _TimeRow extends StatelessWidget {
  const _TimeRow({required this.label, required this.timeMs, this.onNudge, this.isEnabled = true});

  final String label;
  final int timeMs;
  final ValueChanged<int>? onNudge;
  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final nudge = onNudge;
    final steps = [
      (l10n.trimSongBack1s, -trimBigStepMs),
      (l10n.trimSongBackTenth, -trimSmallStepMs),
      (l10n.trimSongForwardTenth, trimSmallStepMs),
      (l10n.trimSongForward1s, trimBigStepMs),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide, vertical: AppSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 96, minHeight: AppSizes.minTouchTarget),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: 1,
                  child: Text(
                    label,
                    style: context.appText.note.copyWith(color: colors.onSurfaceVariant),
                  ),
                ),
              ),
              Text(
                formatTrimTime(timeMs),
                style: context.appText.rowTitle.copyWith(
                  color: colors.onSurface,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          // The four steps on their own line, so they stay together on a phone.
          if (nudge != null)
            Wrap(
              spacing: AppSpacing.xs,
              children: [
                for (final (text, delta) in steps)
                  Semantics(
                    label: l10n.trimSongNudgeLabel(label, text),
                    excludeSemantics: true,
                    button: true,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(AppSizes.minTouchTarget, AppSizes.minTouchTarget),
                      ),
                      onPressed: isEnabled ? () => nudge(delta) : null,
                      child: Text(text),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _PreviewButton extends StatelessWidget {
  const _PreviewButton({required this.label, required this.isPlaying, required this.onPressed});

  final String label;
  final bool isPlaying;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => PillButton(
    label: isPlaying ? AppLocalizations.of(context).trimSongStop : label,
    icon: isPlaying ? AppIcons.stop : AppIcons.playArrow,
    style: PillButtonStyle.tonal,
    onPressed: onPressed,
  );
}
