import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/duration_format.dart';
import '../../core/glass/glass_values.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../data/providers.dart' show tuningProvider;
import 'flex_wrap.dart';
import 'trim_parts.dart';
import 'trim_selection.dart';
import 'trim_text.dart';
import 'trim_view_model.dart';

/// Start, End and New length (`.tr-times`).
class TrimTimes extends ConsumerWidget {
  const TrimTimes({super.key, required this.songId, required this.isLandscape});

  final int songId;
  final bool isLandscape;

  static const double _minCardWidth = 98;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final selection = ref.watch(
      trimSongViewModelProvider(songId).select((state) => state.selection!),
    );
    String lengthOf(int ms) => formatSongDuration(Duration(milliseconds: ms));
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.listSide,
        isLandscape ? 8 : 18,
        AppSpacing.listSide,
        0,
      ),
      child: FlexWrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        minChildWidth: _minCardWidth,
        isContentSized: true,
        children: [
          _TimeCard(
            label: l10n.trimSongStart,
            time: formatTrimTime(selection.startMs, l10n.localeName),
            isLandscape: isLandscape,
          ),
          _TimeCard(
            label: l10n.trimSongEnd,
            time: formatTrimTime(selection.endMs, l10n.localeName),
            isLandscape: isLandscape,
          ),
          _TimeCard(
            label: l10n.trimSongNewLength,
            time: lengthOf(selection.keptMs),
            note: l10n.trimSongOldLength(lengthOf(selection.durationMs)),
            isLandscape: isLandscape,
          ),
        ],
      ),
    );
  }
}

class _TimeCard extends StatelessWidget {
  const _TimeCard({required this.label, required this.time, required this.isLandscape, this.note});

  final String label;
  final String time;
  final bool isLandscape;

  /// The old length; this card has the secondary colour.
  final String? note;

  static const double _noteOpacity = 0.8;
  static const double _gap = 2;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final note = this.note;
    final isLength = note != null;
    final textColor = isLength ? colors.onSecondaryContainer : colors.onSurface;
    final small = Theme.of(context).textTheme.bodySmall!;
    final labelText = Text(
      label,
      style: small.copyWith(color: isLength ? textColor : colors.onSurfaceVariant),
    );
    final timeText = Text(time, style: TrimText.time.copyWith(color: textColor));
    final noteText = note == null
        ? null
        : Text(
            note,
            style: small.copyWith(color: textColor.withValues(alpha: _noteOpacity)),
          );
    return MergeSemantics(
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: isLandscape ? 6 : 10),
        decoration: BoxDecoration(
          color: isLength ? colors.secondaryContainer : colors.surfaceContainer,
          borderRadius: AppRadii.cardRadius,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            labelText,
            if (isLandscape)
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  timeText,
                  if (noteText != null) ...[
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        heightFactor: 1,
                        child: noteText,
                      ),
                    ),
                  ],
                ],
              )
            else ...[
              const SizedBox(height: _gap),
              // Beside the taller New length card, the time stands in the middle of what is left.
              if (noteText == null)
                Expanded(
                  child: Align(alignment: AlignmentDirectional.centerStart, child: timeText),
                )
              else ...[
                timeText,
                const SizedBox(height: _gap),
                noteText,
              ],
            ],
          ],
        ),
      ),
    );
  }
}

/// "Play" and "Play the last 3 s", each "Stop" while it plays, and the tip about tapping.
class TrimPlayButtons extends ConsumerWidget {
  const TrimPlayButtons({super.key, required this.songId, required this.isLandscape});

  final int songId;
  final bool isLandscape;

  static const double _gap = 10;
  static const EdgeInsets _buttonPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 10);
  static const double _iconGap = 6;
  static const double _tipIconSize = 18;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final preview = ref.watch(trimSongViewModelProvider(songId).select((state) => state.preview));
    final viewModel = ref.read(trimSongViewModelProvider(songId).notifier);
    final isLastPlaying = preview == TrimPreviewKind.last;
    final isPlaying = preview != TrimPreviewKind.none && !isLastPlaying;
    Icon icon(IconData idle, {required bool isPlaying}) =>
        Icon(isPlaying ? AppIcons.stop : idle, size: TrimButton.iconSize, fill: isPlaying ? 1 : 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.listSide,
            isLandscape ? 2 : 16,
            AppSpacing.listSide,
            0,
          ),
          child: FlexWrap(
            spacing: _gap,
            runSpacing: _gap,
            children: [
              TrimButton(
                label: isPlaying ? l10n.trimSongStop : l10n.trimSongPlay,
                leading: icon(AppIcons.playArrow, isPlaying: isPlaying),
                color: isPlaying ? colors.inverseSurface : colors.primary,
                textColor: isPlaying ? colors.onInverseSurface : colors.onPrimary,
                padding: _buttonPadding,
                gap: _iconGap,
                onPressed: () => viewModel.togglePreview(TrimPreviewKind.fromStart),
              ),
              TrimButton(
                label: isLastPlaying
                    ? l10n.trimSongStop
                    : l10n.trimSongPlayLast(ref.watch(tuningProvider).trimSong.previewLastSeconds),
                leading: icon(AppIcons.skipNext, isPlaying: isLastPlaying),
                color: isLastPlaying ? colors.primary : Colors.transparent,
                textColor: isLastPlaying ? colors.onPrimary : colors.onSurface,
                isOutlined: !isLastPlaying,
                padding: _buttonPadding,
                gap: _iconGap,
                onPressed: () => viewModel.togglePreview(TrimPreviewKind.last),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.textSide, 10, AppSpacing.textSide, 0),
          child: Row(
            children: [
              Icon(AppIcons.touchApp, size: _tipIconSize, color: colors.onSurfaceVariant),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  l10n.trimSongTapTip,
                  style: context.appText.note.copyWith(color: colors.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// "Fine-tune": −1 s, −0.1 s, +0.1 s and +1 s for the start and the end.
class TrimFineTune extends ConsumerWidget {
  const TrimFineTune({super.key, required this.songId, required this.isLandscape});

  final int songId;
  final bool isLandscape;

  /// The capsules are 44 high and 10 apart, and their buttons 48 to touch.
  static const double _rowGap = 10 - 2 * _StepButtons.touchMargin;
  static const double _labelWidth = 44;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.textSide,
            isLandscape ? 12 : 22,
            AppSpacing.textSide,
            6 - _StepButtons.touchMargin,
          ),
          child: Semantics(
            header: true,
            child: Text(
              l10n.trimSongFineTune,
              style: TrimText.heading.copyWith(color: colors.primary),
            ),
          ),
        ),
        for (final edge in TrimEdge.values)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.listSide,
              0,
              AppSpacing.listSide,
              _rowGap,
            ),
            child: FlexWrap(
              spacing: AppSpacing.md,
              runSpacing: 6,
              isContentSized: true,
              keepsFirstWidth: true,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: _labelWidth),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: AppSpacing.xs),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      widthFactor: 1,
                      heightFactor: 1,
                      child: Text(
                        edge == TrimEdge.start ? l10n.trimSongStart : l10n.trimSongEnd,
                        style: TrimText.fineLabel.copyWith(color: colors.onSurface),
                      ),
                    ),
                  ),
                ),
                _StepButtons(songId: songId, edge: edge),
              ],
            ),
          ),
      ],
    );
  }
}

/// The four buttons in one capsule (`.tr-seg`, in the look of the app's choice buttons).
class _StepButtons extends ConsumerWidget {
  const _StepButtons({required this.songId, required this.edge});

  final int songId;
  final TrimEdge edge;

  static const double _height = 44;
  static const double _radius = 24;
  static const double touchMargin = (AppSizes.minTouchTarget - _height) / 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tuning = ref.watch(tuningProvider).trimSong;
    final controls = GlassControlColors.of(context);
    final isStart = edge == TrimEdge.start;
    String spoken(int ms) {
      final seconds = ms.abs() / Duration.millisecondsPerSecond;
      if (ms < 0) {
        return isStart ? l10n.trimSongStartEarlier(seconds) : l10n.trimSongEndEarlier(seconds);
      }
      return isStart ? l10n.trimSongStartLater(seconds) : l10n.trimSongEndLater(seconds);
    }

    String shown(int ms) {
      final seconds = ms.abs() / Duration.millisecondsPerSecond;
      return ms < 0 ? l10n.trimSongStepBack(seconds) : l10n.trimSongStepForward(seconds);
    }

    return Stack(
      children: [
        Positioned.fill(
          top: touchMargin,
          bottom: touchMargin,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: controls.well,
              borderRadius: BorderRadius.circular(_radius),
              border: Border.all(
                color: controls.tone.hairline(controls.colors),
                width: GlassLayers.hairlineWidth,
              ),
            ),
          ),
        ),
        Material(
          type: MaterialType.transparency,
          child: Row(
            children: [
              for (final stepMs in [
                -tuning.bigStepMs,
                -tuning.smallStepMs,
                tuning.smallStepMs,
                tuning.bigStepMs,
              ])
                Expanded(
                  child: Semantics(
                    button: true,
                    label: spoken(stepMs),
                    excludeSemantics: true,
                    onTap: () => _nudge(ref, stepMs),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(_radius),
                      onTap: () => _nudge(ref, stepMs),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
                        padding: const EdgeInsets.all(AppSpacing.xs),
                        alignment: Alignment.center,
                        // At 200% text the four don't fit side by side at their full size.
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            shown(stepMs),
                            style: TrimText.step.copyWith(color: controls.colors.onSurface),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  void _nudge(WidgetRef ref, int stepMs) =>
      ref.read(trimSongViewModelProvider(songId).notifier).nudge(edge, stepMs);
}
